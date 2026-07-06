; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_tag_ptrs = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_lengths = internal unnamed_addr global [16 x i32] zeroinitializer
@pyib_list_capacities = internal unnamed_addr global [16 x i32] zeroinitializer
@pyib_next_list_id = internal unnamed_addr global i32 0
@pyib_dict_key_values = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_dict_key_tags = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_dict_values = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_dict_value_tags = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_dict_lengths = internal unnamed_addr global [16 x i32] zeroinitializer
@pyib_dict_capacities = internal unnamed_addr global [16 x i32] zeroinitializer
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
  %list_length_ptr.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %0
  store i32 0, ptr %list_length_ptr.i, align 4
  %list_capacity_ptr.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %0
  store i32 8, ptr %list_capacity_ptr.i, align 4
  %list_values_alloc.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %0
  %list_tag_base_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %0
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
  %dict_length_ptr.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %3
  store i32 0, ptr %dict_length_ptr.i, align 4
  %dict_capacity_ptr.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_capacities, i64 0, i64 %3
  store i32 8, ptr %dict_capacity_ptr.i, align 4
  %dict_key_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %3
  store ptr %dict_key_values_alloc.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %3
  store ptr %dict_key_tags_alloc.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %3
  store ptr %dict_values_alloc.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags_slot.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %3
  store ptr %dict_value_tags_alloc.i, ptr %dict_value_tags_slot.i, align 8
  %list_value_base59.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base62.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_value.i = load double, ptr %list_value_base59.i, align 8
  %list_tag.i = load i32, ptr %list_tag_base62.i, align 4
  %dict_len.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going2373.not.i = icmp eq i32 %dict_len.i, 0
  br i1 %dict_find_keep_going2373.not.i, label %dict_find_after.i, label %dict_find_body.i.preheader

dict_find_body.i.preheader:                       ; preds = %list_grow_after20.i
  %xtraiter = and i32 %dict_len.i, 1
  %4 = icmp eq i32 %dict_len.i, 1
  br i1 %4, label %dict_find_after.i.loopexit.unr-lcssa, label %dict_find_body.i.preheader.new

dict_find_body.i.preheader.new:                   ; preds = %dict_find_body.i.preheader
  %unroll_iter = and i32 %dict_len.i, -2
  br label %dict_find_body.i

dict_find_body.i:                                 ; preds = %dict_find_body.i, %dict_find_body.i.preheader.new
  %dict_find_next23712375.i = phi i32 [ 0, %dict_find_body.i.preheader.new ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result23722374.i = phi i32 [ -1, %dict_find_body.i.preheader.new ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %niter = phi i32 [ 0, %dict_find_body.i.preheader.new ], [ %niter.next.1, %dict_find_body.i ]
  %dict_find_not_found_yet.i = icmp eq i32 %dict_find_next_result23722374.i, -1
  %5 = sext i32 %dict_find_next23712375.i to i64
  %dict_key_value_ptr.i = getelementptr inbounds double, ptr %dict_key_values_alloc.i, i64 %5
  %dict_key_value.i = load double, ptr %dict_key_value_ptr.i, align 8
  %dict_key_tag_ptr.i = getelementptr inbounds i32, ptr %dict_key_tags_alloc.i, i64 %5
  %dict_key_tag.i = load i32, ptr %dict_key_tag_ptr.i, align 4
  %value_tag_eq.i = icmp eq i32 %dict_key_tag.i, %list_tag.i
  %value_eq.i = fcmp oeq double %dict_key_value.i, %list_value.i
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %dict_find_should_store.i = and i1 %dict_find_not_found_yet.i, %runtime_eq.i
  %dict_find_next_result.i = select i1 %dict_find_should_store.i, i32 %dict_find_next23712375.i, i32 %dict_find_next_result23722374.i
  %dict_find_next.i = or disjoint i32 %dict_find_next23712375.i, 1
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
  %dict_find_next.i.1 = add nuw i32 %dict_find_next23712375.i, 2
  %niter.next.1 = add i32 %niter, 2
  %niter.ncmp.1.not = icmp eq i32 %niter.next.1, %unroll_iter
  br i1 %niter.ncmp.1.not, label %dict_find_after.i.loopexit.unr-lcssa, label %dict_find_body.i

dict_find_after.i.loopexit.unr-lcssa:             ; preds = %dict_find_body.i, %dict_find_body.i.preheader
  %dict_find_next_result.i.lcssa.ph = phi i32 [ undef, %dict_find_body.i.preheader ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %dict_find_next23712375.i.unr = phi i32 [ 0, %dict_find_body.i.preheader ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result23722374.i.unr = phi i32 [ -1, %dict_find_body.i.preheader ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %dict_find_after.i, label %dict_find_body.i.epil

dict_find_body.i.epil:                            ; preds = %dict_find_after.i.loopexit.unr-lcssa
  %dict_find_not_found_yet.i.epil = icmp eq i32 %dict_find_next_result23722374.i.unr, -1
  %7 = sext i32 %dict_find_next23712375.i.unr to i64
  %dict_key_value_ptr.i.epil = getelementptr inbounds double, ptr %dict_key_values_alloc.i, i64 %7
  %dict_key_value.i.epil = load double, ptr %dict_key_value_ptr.i.epil, align 8
  %dict_key_tag_ptr.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_alloc.i, i64 %7
  %dict_key_tag.i.epil = load i32, ptr %dict_key_tag_ptr.i.epil, align 4
  %value_tag_eq.i.epil = icmp eq i32 %dict_key_tag.i.epil, %list_tag.i
  %value_eq.i.epil = fcmp oeq double %dict_key_value.i.epil, %list_value.i
  %runtime_eq.i.epil = and i1 %value_eq.i.epil, %value_tag_eq.i.epil
  %dict_find_should_store.i.epil = and i1 %dict_find_not_found_yet.i.epil, %runtime_eq.i.epil
  %dict_find_next_result.i.epil = select i1 %dict_find_should_store.i.epil, i32 %dict_find_next23712375.i.unr, i32 %dict_find_next_result23722374.i.unr
  br label %dict_find_after.i

dict_find_after.i:                                ; preds = %dict_find_body.i.epil, %dict_find_after.i.loopexit.unr-lcssa, %list_grow_after20.i
  %dict_find_next_result2372.lcssa.i = phi i32 [ -1, %list_grow_after20.i ], [ %dict_find_next_result.i.lcssa.ph, %dict_find_after.i.loopexit.unr-lcssa ], [ %dict_find_next_result.i.epil, %dict_find_body.i.epil ]
  %dict_not_found.i = icmp eq i32 %dict_find_next_result2372.lcssa.i, -1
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
  %dict_store_index.i = select i1 %dict_not_found.i, i32 %dict_len.i, i32 %dict_find_next_result2372.lcssa.i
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
  %dict_find_keep_going1052379.not.i = icmp eq i32 %dict_next_len.i, 0
  br i1 %dict_find_keep_going1052379.not.i, label %dict_find_after103.i, label %dict_find_body102.i.preheader

dict_find_body102.i.preheader:                    ; preds = %dict_grow_after.i
  %9 = add i32 %dict_len.i, %dict_len_inc.i
  %xtraiter2 = and i32 %dict_next_len.i, 1
  %10 = icmp eq i32 %9, 1
  br i1 %10, label %dict_find_after103.i.loopexit.unr-lcssa, label %dict_find_body102.i.preheader.new

dict_find_body102.i.preheader.new:                ; preds = %dict_find_body102.i.preheader
  %unroll_iter5 = and i32 %dict_next_len.i, -2
  br label %dict_find_body102.i

dict_find_body102.i:                              ; preds = %dict_find_body102.i, %dict_find_body102.i.preheader.new
  %dict_find_next12323772381.i = phi i32 [ 0, %dict_find_body102.i.preheader.new ], [ %dict_find_next123.i.1, %dict_find_body102.i ]
  %dict_find_next_result12123782380.i = phi i32 [ -1, %dict_find_body102.i.preheader.new ], [ %dict_find_next_result121.i.1, %dict_find_body102.i ]
  %niter6 = phi i32 [ 0, %dict_find_body102.i.preheader.new ], [ %niter6.next.1, %dict_find_body102.i ]
  %dict_find_not_found_yet108.i = icmp eq i32 %dict_find_next_result12123782380.i, -1
  %11 = sext i32 %dict_find_next12323772381.i to i64
  %dict_key_value_ptr111.i = getelementptr inbounds double, ptr %dict_key_values_base80.i, i64 %11
  %dict_key_value112.i = load double, ptr %dict_key_value_ptr111.i, align 8
  %dict_key_tag_ptr115.i = getelementptr inbounds i32, ptr %dict_key_tags_base83.i, i64 %11
  %dict_key_tag116.i = load i32, ptr %dict_key_tag_ptr115.i, align 4
  %value_tag_eq117.i = icmp eq i32 %dict_key_tag116.i, %list_tag95.i
  %value_eq118.i = fcmp oeq double %dict_key_value112.i, %list_value94.i
  %runtime_eq119.i = and i1 %value_eq118.i, %value_tag_eq117.i
  %dict_find_should_store120.i = and i1 %dict_find_not_found_yet108.i, %runtime_eq119.i
  %dict_find_next_result121.i = select i1 %dict_find_should_store120.i, i32 %dict_find_next12323772381.i, i32 %dict_find_next_result12123782380.i
  %dict_find_next123.i = or disjoint i32 %dict_find_next12323772381.i, 1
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
  %dict_find_next123.i.1 = add nuw i32 %dict_find_next12323772381.i, 2
  %niter6.next.1 = add i32 %niter6, 2
  %niter6.ncmp.1.not = icmp eq i32 %niter6.next.1, %unroll_iter5
  br i1 %niter6.ncmp.1.not, label %dict_find_after103.i.loopexit.unr-lcssa, label %dict_find_body102.i

dict_find_after103.i.loopexit.unr-lcssa:          ; preds = %dict_find_body102.i, %dict_find_body102.i.preheader
  %dict_find_next_result121.i.lcssa.ph = phi i32 [ undef, %dict_find_body102.i.preheader ], [ %dict_find_next_result121.i.1, %dict_find_body102.i ]
  %dict_find_next12323772381.i.unr = phi i32 [ 0, %dict_find_body102.i.preheader ], [ %dict_find_next123.i.1, %dict_find_body102.i ]
  %dict_find_next_result12123782380.i.unr = phi i32 [ -1, %dict_find_body102.i.preheader ], [ %dict_find_next_result121.i.1, %dict_find_body102.i ]
  %lcmp.mod3.not = icmp eq i32 %xtraiter2, 0
  br i1 %lcmp.mod3.not, label %dict_find_after103.i, label %dict_find_body102.i.epil

dict_find_body102.i.epil:                         ; preds = %dict_find_after103.i.loopexit.unr-lcssa
  %dict_find_not_found_yet108.i.epil = icmp eq i32 %dict_find_next_result12123782380.i.unr, -1
  %13 = sext i32 %dict_find_next12323772381.i.unr to i64
  %dict_key_value_ptr111.i.epil = getelementptr inbounds double, ptr %dict_key_values_base80.i, i64 %13
  %dict_key_value112.i.epil = load double, ptr %dict_key_value_ptr111.i.epil, align 8
  %dict_key_tag_ptr115.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base83.i, i64 %13
  %dict_key_tag116.i.epil = load i32, ptr %dict_key_tag_ptr115.i.epil, align 4
  %value_tag_eq117.i.epil = icmp eq i32 %dict_key_tag116.i.epil, %list_tag95.i
  %value_eq118.i.epil = fcmp oeq double %dict_key_value112.i.epil, %list_value94.i
  %runtime_eq119.i.epil = and i1 %value_eq118.i.epil, %value_tag_eq117.i.epil
  %dict_find_should_store120.i.epil = and i1 %dict_find_not_found_yet108.i.epil, %runtime_eq119.i.epil
  %dict_find_next_result121.i.epil = select i1 %dict_find_should_store120.i.epil, i32 %dict_find_next12323772381.i.unr, i32 %dict_find_next_result12123782380.i.unr
  br label %dict_find_after103.i

dict_find_after103.i:                             ; preds = %dict_find_body102.i.epil, %dict_find_after103.i.loopexit.unr-lcssa, %dict_grow_after.i
  %dict_find_next_result1212378.lcssa.i = phi i32 [ -1, %dict_grow_after.i ], [ %dict_find_next_result121.i.lcssa.ph, %dict_find_after103.i.loopexit.unr-lcssa ], [ %dict_find_next_result121.i.epil, %dict_find_body102.i.epil ]
  %dict_not_found125.i = icmp eq i32 %dict_find_next_result1212378.lcssa.i, -1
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
  %dict_store_index146.i = select i1 %dict_not_found125.i, i32 %dict_next_len.i, i32 %dict_find_next_result1212378.lcssa.i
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
  %dict_find_keep_going1992386.not.i = icmp eq i32 %dict_next_len160.i, 0
  br i1 %dict_find_keep_going1992386.not.i, label %dict_find_after197.i, label %dict_find_body196.i.preheader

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
  %dict_find_next21723842388.i = phi i32 [ 0, %dict_find_body196.i.preheader.new ], [ %dict_find_next217.i.1, %dict_find_body196.i ]
  %dict_find_next_result21523852387.i = phi i32 [ -1, %dict_find_body196.i.preheader.new ], [ %dict_find_next_result215.i.1, %dict_find_body196.i ]
  %niter11 = phi i32 [ 0, %dict_find_body196.i.preheader.new ], [ %niter11.next.1, %dict_find_body196.i ]
  %dict_find_not_found_yet202.i = icmp eq i32 %dict_find_next_result21523852387.i, -1
  %18 = sext i32 %dict_find_next21723842388.i to i64
  %dict_key_value_ptr205.i = getelementptr inbounds double, ptr %dict_key_values_base148.i, i64 %18
  %dict_key_value206.i = load double, ptr %dict_key_value_ptr205.i, align 8
  %dict_key_tag_ptr209.i = getelementptr inbounds i32, ptr %dict_key_tags_base151.i, i64 %18
  %dict_key_tag210.i = load i32, ptr %dict_key_tag_ptr209.i, align 4
  %value_tag_eq211.i = icmp eq i32 %dict_key_tag210.i, 0
  %value_eq212.i = fcmp oeq double %dict_key_value206.i, 1.000000e+00
  %runtime_eq213.i = and i1 %value_eq212.i, %value_tag_eq211.i
  %dict_find_should_store214.i = and i1 %dict_find_not_found_yet202.i, %runtime_eq213.i
  %dict_find_next_result215.i = select i1 %dict_find_should_store214.i, i32 %dict_find_next21723842388.i, i32 %dict_find_next_result21523852387.i
  %dict_find_next217.i = or disjoint i32 %dict_find_next21723842388.i, 1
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
  %dict_find_next217.i.1 = add nuw i32 %dict_find_next21723842388.i, 2
  %niter11.next.1 = add i32 %niter11, 2
  %niter11.ncmp.1.not = icmp eq i32 %niter11.next.1, %unroll_iter10
  br i1 %niter11.ncmp.1.not, label %dict_find_after197.i.loopexit.unr-lcssa, label %dict_find_body196.i

dict_find_after197.i.loopexit.unr-lcssa:          ; preds = %dict_find_body196.i, %dict_find_body196.i.preheader
  %dict_find_next_result215.i.lcssa.ph = phi i32 [ undef, %dict_find_body196.i.preheader ], [ %dict_find_next_result215.i.1, %dict_find_body196.i ]
  %dict_find_next21723842388.i.unr = phi i32 [ 0, %dict_find_body196.i.preheader ], [ %dict_find_next217.i.1, %dict_find_body196.i ]
  %dict_find_next_result21523852387.i.unr = phi i32 [ -1, %dict_find_body196.i.preheader ], [ %dict_find_next_result215.i.1, %dict_find_body196.i ]
  %lcmp.mod8.not = icmp eq i32 %xtraiter7, 0
  br i1 %lcmp.mod8.not, label %dict_find_after197.i, label %dict_find_body196.i.epil

dict_find_body196.i.epil:                         ; preds = %dict_find_after197.i.loopexit.unr-lcssa
  %dict_find_not_found_yet202.i.epil = icmp eq i32 %dict_find_next_result21523852387.i.unr, -1
  %20 = sext i32 %dict_find_next21723842388.i.unr to i64
  %dict_key_value_ptr205.i.epil = getelementptr inbounds double, ptr %dict_key_values_base148.i, i64 %20
  %dict_key_value206.i.epil = load double, ptr %dict_key_value_ptr205.i.epil, align 8
  %dict_key_tag_ptr209.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base151.i, i64 %20
  %dict_key_tag210.i.epil = load i32, ptr %dict_key_tag_ptr209.i.epil, align 4
  %value_tag_eq211.i.epil = icmp eq i32 %dict_key_tag210.i.epil, 0
  %value_eq212.i.epil = fcmp oeq double %dict_key_value206.i.epil, 1.000000e+00
  %runtime_eq213.i.epil = and i1 %value_eq212.i.epil, %value_tag_eq211.i.epil
  %dict_find_should_store214.i.epil = and i1 %dict_find_not_found_yet202.i.epil, %runtime_eq213.i.epil
  %dict_find_next_result215.i.epil = select i1 %dict_find_should_store214.i.epil, i32 %dict_find_next21723842388.i.unr, i32 %dict_find_next_result21523852387.i.unr
  br label %dict_find_after197.i

dict_find_after197.i:                             ; preds = %dict_find_body196.i.epil, %dict_find_after197.i.loopexit.unr-lcssa, %dict_grow_after130.i
  %dict_find_next_result2152385.lcssa.i = phi i32 [ -1, %dict_grow_after130.i ], [ %dict_find_next_result215.i.lcssa.ph, %dict_find_after197.i.loopexit.unr-lcssa ], [ %dict_find_next_result215.i.epil, %dict_find_body196.i.epil ]
  %21 = sext i32 %dict_find_next_result2152385.lcssa.i to i64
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
  %putchar2291.i = tail call i32 @putchar(i32 91)
  %list_len_id.i = fptoui double %dict_value.i to i32
  %22 = sext i32 %list_len_id.i to i64
  %list_length_ptr236.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %22
  %list_len237.i = load i32, ptr %list_length_ptr236.i, align 4
  %print_list_keep_going2395.not.i = icmp eq i32 %list_len237.i, 0
  br i1 %print_list_keep_going2395.not.i, label %print_list_after.i, label %print_list_body.lr.ph.i

print_list_body.lr.ph.i:                          ; preds = %print_list.i
  %list_value_base_slot240.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %22
  %list_value_base241.peel.i = load ptr, ptr %list_value_base_slot240.i, align 8
  %list_value246.peel.i = load double, ptr %list_value_base241.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value246.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len237.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_tuple.i:                                    ; preds = %dict_find_after197.i
  %putchar2287.i = tail call i32 @putchar(i32 40)
  %list_len_id249.i = fptoui double %dict_value.i to i32
  %23 = sext i32 %list_len_id249.i to i64
  %list_length_ptr250.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %23
  %list_len251.i = load i32, ptr %list_length_ptr250.i, align 4
  %cond.i = icmp eq i32 %list_len251.i, 0
  br i1 %cond.i, label %print_tuple_close.i, label %print_list_body254.lr.ph.i

print_list_body254.lr.ph.i:                       ; preds = %print_tuple.i
  %list_value_base_slot264.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %23
  %list_value_base265.peel.i = load ptr, ptr %list_value_base_slot264.i, align 8
  %list_value270.peel.i = load double, ptr %list_value_base265.peel.i, align 8
  %print_inline_number_call272.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value270.peel.i)
  %cond2511.i = icmp eq i32 %list_len251.i, 1
  br i1 %cond2511.i, label %print_tuple_single_comma.i, label %print_list_body254.i

print_dict.i:                                     ; preds = %dict_find_after197.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id276.i = fptoui double %dict_value.i to i32
  %24 = sext i32 %dict_len_id276.i to i64
  %dict_length_ptr277.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %24
  %dict_len278.i = load i32, ptr %dict_length_ptr277.i, align 4
  %print_dict_keep_going2391.not.i = icmp eq i32 %dict_len278.i, 0
  br i1 %print_dict_keep_going2391.not.i, label %print_dict_after.i, label %print_dict_body.lr.ph.i

print_dict_body.lr.ph.i:                          ; preds = %print_dict.i
  %dict_key_values_slot280.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %24
  %dict_values_slot286.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %24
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
  %dict_find_keep_going3372399.not.i = icmp eq i32 %dict_len330.i, 0
  br i1 %dict_find_keep_going3372399.not.i, label %dict_find_after335.i, label %dict_find_body334.lr.ph.i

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
  %puts2295.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts2294.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %print_after.i

print_string_0.i:                                 ; preds = %print_string.i
  %puts2285.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %print_after.i

print_string_1.i:                                 ; preds = %print_string.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_body.lr.ph.i, %print_list_body.i
  %storemerge22922396.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_body.lr.ph.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base241.i = load ptr, ptr %list_value_base_slot240.i, align 8
  %26 = sext i32 %storemerge22922396.i to i64
  %list_value_ptr242.i = getelementptr inbounds double, ptr %list_value_base241.i, i64 %26
  %list_value246.i = load double, ptr %list_value_ptr242.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value246.i)
  %print_list_next.i = add nuw i32 %storemerge22922396.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len237.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_body.lr.ph.i, %print_list.i
  %puts2293.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %print_after.i

print_list_body254.i:                             ; preds = %print_list_body254.lr.ph.i, %print_list_body254.i
  %storemerge22882394.i = phi i32 [ %print_list_next274.i, %print_list_body254.i ], [ 1, %print_list_body254.lr.ph.i ]
  %print_list_comma_call262.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base265.i = load ptr, ptr %list_value_base_slot264.i, align 8
  %27 = sext i32 %storemerge22882394.i to i64
  %list_value_ptr266.i = getelementptr inbounds double, ptr %list_value_base265.i, i64 %27
  %list_value270.i = load double, ptr %list_value_ptr266.i, align 8
  %print_inline_number_call272.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value270.i)
  %print_list_next274.i = add nuw i32 %storemerge22882394.i, 1
  %print_list_keep_going257.i = icmp ult i32 %print_list_next274.i, %list_len251.i
  br i1 %print_list_keep_going257.i, label %print_list_body254.i, label %print_tuple_close.i, !llvm.loop !2

print_tuple_single_comma.i:                       ; preds = %print_list_body254.lr.ph.i
  %putchar2289.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close.i

print_tuple_close.i:                              ; preds = %print_list_body254.i, %print_tuple_single_comma.i, %print_tuple.i
  %puts2290.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %print_after.i

print_dict_body.i:                                ; preds = %print_dict_body.lr.ph.i, %print_dict_body.i
  %storemerge2392.i = phi i32 [ %print_dict_next.i, %print_dict_body.i ], [ 1, %print_dict_body.lr.ph.i ]
  %print_dict_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_base281.i = load ptr, ptr %dict_key_values_slot280.i, align 8
  %28 = sext i32 %storemerge2392.i to i64
  %dict_key_value_ptr282.i = getelementptr inbounds double, ptr %dict_key_values_base281.i, i64 %28
  %print_dict_key.i = load double, ptr %dict_key_value_ptr282.i, align 8
  %dict_values_base287.i = load ptr, ptr %dict_values_slot286.i, align 8
  %dict_value_ptr288.i = getelementptr inbounds double, ptr %dict_values_base287.i, i64 %28
  %print_dict_value289.i = load double, ptr %dict_value_ptr288.i, align 8
  %print_inline_number_call293.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key.i)
  %print_dict_colon.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call294.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value289.i)
  %print_dict_next.i = add nuw i32 %storemerge2392.i, 1
  %print_dict_keep_going.i = icmp ult i32 %print_dict_next.i, %dict_len278.i
  br i1 %print_dict_keep_going.i, label %print_dict_body.i, label %print_dict_after.i, !llvm.loop !3

print_dict_after.i:                               ; preds = %print_dict_body.i, %print_dict_body.lr.ph.i, %print_dict.i
  %puts2286.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %print_after.i

dict_find_body334.i:                              ; preds = %dict_find_body334.i, %dict_find_body334.lr.ph.i.new
  %dict_find_next35523972401.i = phi i32 [ 0, %dict_find_body334.lr.ph.i.new ], [ %dict_find_next355.i.1, %dict_find_body334.i ]
  %dict_find_next_result35323982400.i = phi i32 [ -1, %dict_find_body334.lr.ph.i.new ], [ %dict_find_next_result353.i.1, %dict_find_body334.i ]
  %niter16 = phi i32 [ 0, %dict_find_body334.lr.ph.i.new ], [ %niter16.next.1, %dict_find_body334.i ]
  %dict_find_not_found_yet340.i = icmp eq i32 %dict_find_next_result35323982400.i, -1
  %29 = sext i32 %dict_find_next35523972401.i to i64
  %dict_key_value_ptr343.i = getelementptr inbounds double, ptr %dict_key_values_base342.i, i64 %29
  %dict_key_value344.i = load double, ptr %dict_key_value_ptr343.i, align 8
  %dict_key_tag_ptr347.i = getelementptr inbounds i32, ptr %dict_key_tags_base346.i, i64 %29
  %dict_key_tag348.i = load i32, ptr %dict_key_tag_ptr347.i, align 4
  %value_tag_eq349.i = icmp eq i32 %dict_key_tag348.i, 0
  %value_eq350.i = fcmp oeq double %dict_key_value344.i, 2.000000e+00
  %runtime_eq351.i = and i1 %value_eq350.i, %value_tag_eq349.i
  %dict_find_should_store352.i = and i1 %dict_find_not_found_yet340.i, %runtime_eq351.i
  %dict_find_next_result353.i = select i1 %dict_find_should_store352.i, i32 %dict_find_next35523972401.i, i32 %dict_find_next_result35323982400.i
  %dict_find_next355.i = or disjoint i32 %dict_find_next35523972401.i, 1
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
  %dict_find_next355.i.1 = add nuw i32 %dict_find_next35523972401.i, 2
  %niter16.next.1 = add i32 %niter16, 2
  %niter16.ncmp.1.not = icmp eq i32 %niter16.next.1, %unroll_iter15
  br i1 %niter16.ncmp.1.not, label %dict_find_after335.i.loopexit.unr-lcssa, label %dict_find_body334.i

dict_find_after335.i.loopexit.unr-lcssa:          ; preds = %dict_find_body334.i, %dict_find_body334.lr.ph.i
  %dict_find_next_result353.i.lcssa.ph = phi i32 [ undef, %dict_find_body334.lr.ph.i ], [ %dict_find_next_result353.i.1, %dict_find_body334.i ]
  %dict_find_next35523972401.i.unr = phi i32 [ 0, %dict_find_body334.lr.ph.i ], [ %dict_find_next355.i.1, %dict_find_body334.i ]
  %dict_find_next_result35323982400.i.unr = phi i32 [ -1, %dict_find_body334.lr.ph.i ], [ %dict_find_next_result353.i.1, %dict_find_body334.i ]
  %lcmp.mod13.not = icmp eq i32 %xtraiter12, 0
  br i1 %lcmp.mod13.not, label %dict_find_after335.i, label %dict_find_body334.i.epil

dict_find_body334.i.epil:                         ; preds = %dict_find_after335.i.loopexit.unr-lcssa
  %dict_find_not_found_yet340.i.epil = icmp eq i32 %dict_find_next_result35323982400.i.unr, -1
  %31 = sext i32 %dict_find_next35523972401.i.unr to i64
  %dict_key_value_ptr343.i.epil = getelementptr inbounds double, ptr %dict_key_values_base342.i, i64 %31
  %dict_key_value344.i.epil = load double, ptr %dict_key_value_ptr343.i.epil, align 8
  %dict_key_tag_ptr347.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base346.i, i64 %31
  %dict_key_tag348.i.epil = load i32, ptr %dict_key_tag_ptr347.i.epil, align 4
  %value_tag_eq349.i.epil = icmp eq i32 %dict_key_tag348.i.epil, 0
  %value_eq350.i.epil = fcmp oeq double %dict_key_value344.i.epil, 2.000000e+00
  %runtime_eq351.i.epil = and i1 %value_eq350.i.epil, %value_tag_eq349.i.epil
  %dict_find_should_store352.i.epil = and i1 %dict_find_not_found_yet340.i.epil, %runtime_eq351.i.epil
  %dict_find_next_result353.i.epil = select i1 %dict_find_should_store352.i.epil, i32 %dict_find_next35523972401.i.unr, i32 %dict_find_next_result35323982400.i.unr
  br label %dict_find_after335.i

dict_find_after335.i:                             ; preds = %dict_find_body334.i.epil, %dict_find_after335.i.loopexit.unr-lcssa, %print_after.i
  %dict_find_next_result3532398.lcssa.i = phi i32 [ -1, %print_after.i ], [ %dict_find_next_result353.i.lcssa.ph, %dict_find_after335.i.loopexit.unr-lcssa ], [ %dict_find_next_result353.i.epil, %dict_find_body334.i.epil ]
  %dict_values_base358.i = load ptr, ptr %dict_values_slot.i, align 8
  %32 = sext i32 %dict_find_next_result3532398.lcssa.i to i64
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
  %putchar2305.i = tail call i32 @putchar(i32 91)
  %list_len_id403.i = fptoui double %dict_value363.i to i32
  %33 = sext i32 %list_len_id403.i to i64
  %list_length_ptr404.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %33
  %list_len405.i = load i32, ptr %list_length_ptr404.i, align 4
  %print_list_keep_going4112408.not.i = icmp eq i32 %list_len405.i, 0
  br i1 %print_list_keep_going4112408.not.i, label %print_list_after409.i, label %print_list_body408.lr.ph.i

print_list_body408.lr.ph.i:                       ; preds = %print_list377.i
  %list_value_base_slot418.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %33
  %list_value_base419.peel.i = load ptr, ptr %list_value_base_slot418.i, align 8
  %list_value424.peel.i = load double, ptr %list_value_base419.peel.i, align 8
  %print_inline_number_call426.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value424.peel.i)
  %print_list_keep_going411.peel.not.i = icmp eq i32 %list_len405.i, 1
  br i1 %print_list_keep_going411.peel.not.i, label %print_list_after409.i, label %print_list_body408.i

print_tuple378.i:                                 ; preds = %dict_find_after335.i
  %putchar2301.i = tail call i32 @putchar(i32 40)
  %list_len_id431.i = fptoui double %dict_value363.i to i32
  %34 = sext i32 %list_len_id431.i to i64
  %list_length_ptr432.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %34
  %list_len433.i = load i32, ptr %list_length_ptr432.i, align 4
  %cond2512.i = icmp eq i32 %list_len433.i, 0
  br i1 %cond2512.i, label %print_tuple_close458.i, label %print_list_body436.lr.ph.i

print_list_body436.lr.ph.i:                       ; preds = %print_tuple378.i
  %list_value_base_slot446.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %34
  %list_value_base447.peel.i = load ptr, ptr %list_value_base_slot446.i, align 8
  %list_value452.peel.i = load double, ptr %list_value_base447.peel.i, align 8
  %print_inline_number_call454.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value452.peel.i)
  %cond2513.i = icmp eq i32 %list_len433.i, 1
  br i1 %cond2513.i, label %print_tuple_single_comma457.i, label %print_list_body436.i

print_dict379.i:                                  ; preds = %dict_find_after335.i
  %putchar2298.i = tail call i32 @putchar(i32 123)
  %dict_len_id463.i = fptoui double %dict_value363.i to i32
  %35 = sext i32 %dict_len_id463.i to i64
  %dict_length_ptr464.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %35
  %dict_len465.i = load i32, ptr %dict_length_ptr464.i, align 4
  %print_dict_keep_going4722404.not.i = icmp eq i32 %dict_len465.i, 0
  br i1 %print_dict_keep_going4722404.not.i, label %print_dict_after470.i, label %print_dict_body469.lr.ph.i

print_dict_body469.lr.ph.i:                       ; preds = %print_dict379.i
  %dict_key_values_slot478.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %35
  %dict_values_slot486.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %35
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
  %list_value_base545.i = load ptr, ptr getelementptr inbounds ([16 x ptr], ptr @pyib_list_value_ptrs, i64 6, i64 3), align 8
  %list_value_ptr546.i = getelementptr inbounds double, ptr %list_value_base545.i, i64 %3
  %list_tag_base548.i = load ptr, ptr getelementptr inbounds ([16 x ptr], ptr @pyib_list_tag_ptrs, i64 6, i64 3), align 8
  %list_tag_ptr549.i = getelementptr inbounds i32, ptr %list_tag_base548.i, i64 %3
  store double 2.000000e+00, ptr %list_value_ptr546.i, align 8
  store i32 0, ptr %list_tag_ptr549.i, align 4
  %dict_len575.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going5822412.not.i = icmp eq i32 %dict_len575.i, 0
  br i1 %dict_find_keep_going5822412.not.i, label %dict_find_after580.i, label %dict_find_body579.lr.ph.i

dict_find_body579.lr.ph.i:                        ; preds = %print_after381.i
  %dict_key_values_base587.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base591.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %xtraiter17 = and i32 %dict_len575.i, 1
  %36 = icmp eq i32 %dict_len575.i, 1
  br i1 %36, label %dict_find_after580.i.loopexit.unr-lcssa, label %dict_find_body579.lr.ph.i.new

dict_find_body579.lr.ph.i.new:                    ; preds = %dict_find_body579.lr.ph.i
  %unroll_iter20 = and i32 %dict_len575.i, -2
  br label %dict_find_body579.i

print_true392.i:                                  ; preds = %print_bool375.i
  %puts2309.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %print_after381.i

print_false393.i:                                 ; preds = %print_bool375.i
  %puts2308.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %print_after381.i

print_string_0398.i:                              ; preds = %print_string376.i
  %puts2297.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %print_after381.i

print_string_1399.i:                              ; preds = %print_string376.i
  %puts2296.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after381.i

print_list_body408.i:                             ; preds = %print_list_body408.lr.ph.i, %print_list_body408.i
  %storemerge23062409.i = phi i32 [ %print_list_next428.i, %print_list_body408.i ], [ 1, %print_list_body408.lr.ph.i ]
  %print_list_comma_call416.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base419.i = load ptr, ptr %list_value_base_slot418.i, align 8
  %37 = sext i32 %storemerge23062409.i to i64
  %list_value_ptr420.i = getelementptr inbounds double, ptr %list_value_base419.i, i64 %37
  %list_value424.i = load double, ptr %list_value_ptr420.i, align 8
  %print_inline_number_call426.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value424.i)
  %print_list_next428.i = add nuw i32 %storemerge23062409.i, 1
  %print_list_keep_going411.i = icmp ult i32 %print_list_next428.i, %list_len405.i
  br i1 %print_list_keep_going411.i, label %print_list_body408.i, label %print_list_after409.i, !llvm.loop !4

print_list_after409.i:                            ; preds = %print_list_body408.i, %print_list_body408.lr.ph.i, %print_list377.i
  %puts2307.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %print_after381.i

print_list_body436.i:                             ; preds = %print_list_body436.lr.ph.i, %print_list_body436.i
  %storemerge23022407.i = phi i32 [ %print_list_next456.i, %print_list_body436.i ], [ 1, %print_list_body436.lr.ph.i ]
  %print_list_comma_call444.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base447.i = load ptr, ptr %list_value_base_slot446.i, align 8
  %38 = sext i32 %storemerge23022407.i to i64
  %list_value_ptr448.i = getelementptr inbounds double, ptr %list_value_base447.i, i64 %38
  %list_value452.i = load double, ptr %list_value_ptr448.i, align 8
  %print_inline_number_call454.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value452.i)
  %print_list_next456.i = add nuw i32 %storemerge23022407.i, 1
  %print_list_keep_going439.i = icmp ult i32 %print_list_next456.i, %list_len433.i
  br i1 %print_list_keep_going439.i, label %print_list_body436.i, label %print_tuple_close458.i, !llvm.loop !5

print_tuple_single_comma457.i:                    ; preds = %print_list_body436.lr.ph.i
  %putchar2303.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close458.i

print_tuple_close458.i:                           ; preds = %print_list_body436.i, %print_tuple_single_comma457.i, %print_tuple378.i
  %puts2304.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %print_after381.i

print_dict_body469.i:                             ; preds = %print_dict_body469.lr.ph.i, %print_dict_body469.i
  %storemerge22992405.i = phi i32 [ %print_dict_next498.i, %print_dict_body469.i ], [ 1, %print_dict_body469.lr.ph.i ]
  %print_dict_comma_call477.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_base479.i = load ptr, ptr %dict_key_values_slot478.i, align 8
  %39 = sext i32 %storemerge22992405.i to i64
  %dict_key_value_ptr480.i = getelementptr inbounds double, ptr %dict_key_values_base479.i, i64 %39
  %print_dict_key481.i = load double, ptr %dict_key_value_ptr480.i, align 8
  %dict_values_base487.i = load ptr, ptr %dict_values_slot486.i, align 8
  %dict_value_ptr488.i = getelementptr inbounds double, ptr %dict_values_base487.i, i64 %39
  %print_dict_value489.i = load double, ptr %dict_value_ptr488.i, align 8
  %print_inline_number_call494.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key481.i)
  %print_dict_colon495.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call496.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value489.i)
  %print_dict_next498.i = add nuw i32 %storemerge22992405.i, 1
  %print_dict_keep_going472.i = icmp ult i32 %print_dict_next498.i, %dict_len465.i
  br i1 %print_dict_keep_going472.i, label %print_dict_body469.i, label %print_dict_after470.i, !llvm.loop !6

print_dict_after470.i:                            ; preds = %print_dict_body469.i, %print_dict_body469.lr.ph.i, %print_dict379.i
  %puts2300.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %print_after381.i

dict_find_body579.i:                              ; preds = %dict_find_body579.i, %dict_find_body579.lr.ph.i.new
  %dict_find_next60024102414.i = phi i32 [ 0, %dict_find_body579.lr.ph.i.new ], [ %dict_find_next600.i.1, %dict_find_body579.i ]
  %dict_find_next_result59824112413.i = phi i32 [ -1, %dict_find_body579.lr.ph.i.new ], [ %dict_find_next_result598.i.1, %dict_find_body579.i ]
  %niter21 = phi i32 [ 0, %dict_find_body579.lr.ph.i.new ], [ %niter21.next.1, %dict_find_body579.i ]
  %dict_find_not_found_yet585.i = icmp eq i32 %dict_find_next_result59824112413.i, -1
  %40 = sext i32 %dict_find_next60024102414.i to i64
  %dict_key_value_ptr588.i = getelementptr inbounds double, ptr %dict_key_values_base587.i, i64 %40
  %dict_key_value589.i = load double, ptr %dict_key_value_ptr588.i, align 8
  %dict_key_tag_ptr592.i = getelementptr inbounds i32, ptr %dict_key_tags_base591.i, i64 %40
  %dict_key_tag593.i = load i32, ptr %dict_key_tag_ptr592.i, align 4
  %value_tag_eq594.i = icmp eq i32 %dict_key_tag593.i, 0
  %value_eq595.i = fcmp oeq double %dict_key_value589.i, 1.000000e+00
  %runtime_eq596.i = and i1 %value_eq595.i, %value_tag_eq594.i
  %dict_find_should_store597.i = and i1 %dict_find_not_found_yet585.i, %runtime_eq596.i
  %dict_find_next_result598.i = select i1 %dict_find_should_store597.i, i32 %dict_find_next60024102414.i, i32 %dict_find_next_result59824112413.i
  %dict_find_next600.i = or disjoint i32 %dict_find_next60024102414.i, 1
  %dict_find_not_found_yet585.i.1 = icmp eq i32 %dict_find_next_result598.i, -1
  %41 = sext i32 %dict_find_next600.i to i64
  %dict_key_value_ptr588.i.1 = getelementptr inbounds double, ptr %dict_key_values_base587.i, i64 %41
  %dict_key_value589.i.1 = load double, ptr %dict_key_value_ptr588.i.1, align 8
  %dict_key_tag_ptr592.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base591.i, i64 %41
  %dict_key_tag593.i.1 = load i32, ptr %dict_key_tag_ptr592.i.1, align 4
  %value_tag_eq594.i.1 = icmp eq i32 %dict_key_tag593.i.1, 0
  %value_eq595.i.1 = fcmp oeq double %dict_key_value589.i.1, 1.000000e+00
  %runtime_eq596.i.1 = and i1 %value_eq595.i.1, %value_tag_eq594.i.1
  %dict_find_should_store597.i.1 = and i1 %dict_find_not_found_yet585.i.1, %runtime_eq596.i.1
  %dict_find_next_result598.i.1 = select i1 %dict_find_should_store597.i.1, i32 %dict_find_next600.i, i32 %dict_find_next_result598.i
  %dict_find_next600.i.1 = add nuw i32 %dict_find_next60024102414.i, 2
  %niter21.next.1 = add i32 %niter21, 2
  %niter21.ncmp.1.not = icmp eq i32 %niter21.next.1, %unroll_iter20
  br i1 %niter21.ncmp.1.not, label %dict_find_after580.i.loopexit.unr-lcssa, label %dict_find_body579.i

dict_find_after580.i.loopexit.unr-lcssa:          ; preds = %dict_find_body579.i, %dict_find_body579.lr.ph.i
  %dict_find_next_result598.i.lcssa.ph = phi i32 [ undef, %dict_find_body579.lr.ph.i ], [ %dict_find_next_result598.i.1, %dict_find_body579.i ]
  %dict_find_next60024102414.i.unr = phi i32 [ 0, %dict_find_body579.lr.ph.i ], [ %dict_find_next600.i.1, %dict_find_body579.i ]
  %dict_find_next_result59824112413.i.unr = phi i32 [ -1, %dict_find_body579.lr.ph.i ], [ %dict_find_next_result598.i.1, %dict_find_body579.i ]
  %lcmp.mod18.not = icmp eq i32 %xtraiter17, 0
  br i1 %lcmp.mod18.not, label %dict_find_after580.i, label %dict_find_body579.i.epil

dict_find_body579.i.epil:                         ; preds = %dict_find_after580.i.loopexit.unr-lcssa
  %dict_find_not_found_yet585.i.epil = icmp eq i32 %dict_find_next_result59824112413.i.unr, -1
  %42 = sext i32 %dict_find_next60024102414.i.unr to i64
  %dict_key_value_ptr588.i.epil = getelementptr inbounds double, ptr %dict_key_values_base587.i, i64 %42
  %dict_key_value589.i.epil = load double, ptr %dict_key_value_ptr588.i.epil, align 8
  %dict_key_tag_ptr592.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base591.i, i64 %42
  %dict_key_tag593.i.epil = load i32, ptr %dict_key_tag_ptr592.i.epil, align 4
  %value_tag_eq594.i.epil = icmp eq i32 %dict_key_tag593.i.epil, 0
  %value_eq595.i.epil = fcmp oeq double %dict_key_value589.i.epil, 1.000000e+00
  %runtime_eq596.i.epil = and i1 %value_eq595.i.epil, %value_tag_eq594.i.epil
  %dict_find_should_store597.i.epil = and i1 %dict_find_not_found_yet585.i.epil, %runtime_eq596.i.epil
  %dict_find_next_result598.i.epil = select i1 %dict_find_should_store597.i.epil, i32 %dict_find_next60024102414.i.unr, i32 %dict_find_next_result59824112413.i.unr
  br label %dict_find_after580.i

dict_find_after580.i:                             ; preds = %dict_find_body579.i.epil, %dict_find_after580.i.loopexit.unr-lcssa, %print_after381.i
  %dict_find_next_result5982411.lcssa.i = phi i32 [ -1, %print_after381.i ], [ %dict_find_next_result598.i.lcssa.ph, %dict_find_after580.i.loopexit.unr-lcssa ], [ %dict_find_next_result598.i.epil, %dict_find_body579.i.epil ]
  %dict_values_base603.i = load ptr, ptr %dict_values_slot.i, align 8
  %43 = sext i32 %dict_find_next_result5982411.lcssa.i to i64
  %dict_value_ptr604.i = getelementptr inbounds double, ptr %dict_values_base603.i, i64 %43
  %dict_value_tags_base606.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value608.i = load double, ptr %dict_value_ptr604.i, align 8
  br i1 %dict_find_keep_going5822412.not.i, label %dict_find_after644.i, label %dict_find_body643.lr.ph.i

dict_find_body643.lr.ph.i:                        ; preds = %dict_find_after580.i
  %dict_key_values_base651.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base655.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %xtraiter22 = and i32 %dict_len575.i, 1
  %44 = icmp eq i32 %dict_len575.i, 1
  br i1 %44, label %dict_find_after644.i.loopexit.unr-lcssa, label %dict_find_body643.lr.ph.i.new

dict_find_body643.lr.ph.i.new:                    ; preds = %dict_find_body643.lr.ph.i
  %unroll_iter25 = and i32 %dict_len575.i, -2
  br label %dict_find_body643.i

dict_find_body643.i:                              ; preds = %dict_find_body643.i, %dict_find_body643.lr.ph.i.new
  %dict_find_next66424172421.i = phi i32 [ 0, %dict_find_body643.lr.ph.i.new ], [ %dict_find_next664.i.1, %dict_find_body643.i ]
  %dict_find_next_result66224182420.i = phi i32 [ -1, %dict_find_body643.lr.ph.i.new ], [ %dict_find_next_result662.i.1, %dict_find_body643.i ]
  %niter26 = phi i32 [ 0, %dict_find_body643.lr.ph.i.new ], [ %niter26.next.1, %dict_find_body643.i ]
  %dict_find_not_found_yet649.i = icmp eq i32 %dict_find_next_result66224182420.i, -1
  %45 = sext i32 %dict_find_next66424172421.i to i64
  %dict_key_value_ptr652.i = getelementptr inbounds double, ptr %dict_key_values_base651.i, i64 %45
  %dict_key_value653.i = load double, ptr %dict_key_value_ptr652.i, align 8
  %dict_key_tag_ptr656.i = getelementptr inbounds i32, ptr %dict_key_tags_base655.i, i64 %45
  %dict_key_tag657.i = load i32, ptr %dict_key_tag_ptr656.i, align 4
  %value_tag_eq658.i = icmp eq i32 %dict_key_tag657.i, 0
  %value_eq659.i = fcmp oeq double %dict_key_value653.i, 2.000000e+00
  %runtime_eq660.i = and i1 %value_eq659.i, %value_tag_eq658.i
  %dict_find_should_store661.i = and i1 %dict_find_not_found_yet649.i, %runtime_eq660.i
  %dict_find_next_result662.i = select i1 %dict_find_should_store661.i, i32 %dict_find_next66424172421.i, i32 %dict_find_next_result66224182420.i
  %dict_find_next664.i = or disjoint i32 %dict_find_next66424172421.i, 1
  %dict_find_not_found_yet649.i.1 = icmp eq i32 %dict_find_next_result662.i, -1
  %46 = sext i32 %dict_find_next664.i to i64
  %dict_key_value_ptr652.i.1 = getelementptr inbounds double, ptr %dict_key_values_base651.i, i64 %46
  %dict_key_value653.i.1 = load double, ptr %dict_key_value_ptr652.i.1, align 8
  %dict_key_tag_ptr656.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base655.i, i64 %46
  %dict_key_tag657.i.1 = load i32, ptr %dict_key_tag_ptr656.i.1, align 4
  %value_tag_eq658.i.1 = icmp eq i32 %dict_key_tag657.i.1, 0
  %value_eq659.i.1 = fcmp oeq double %dict_key_value653.i.1, 2.000000e+00
  %runtime_eq660.i.1 = and i1 %value_eq659.i.1, %value_tag_eq658.i.1
  %dict_find_should_store661.i.1 = and i1 %dict_find_not_found_yet649.i.1, %runtime_eq660.i.1
  %dict_find_next_result662.i.1 = select i1 %dict_find_should_store661.i.1, i32 %dict_find_next664.i, i32 %dict_find_next_result662.i
  %dict_find_next664.i.1 = add nuw i32 %dict_find_next66424172421.i, 2
  %niter26.next.1 = add i32 %niter26, 2
  %niter26.ncmp.1.not = icmp eq i32 %niter26.next.1, %unroll_iter25
  br i1 %niter26.ncmp.1.not, label %dict_find_after644.i.loopexit.unr-lcssa, label %dict_find_body643.i

dict_find_after644.i.loopexit.unr-lcssa:          ; preds = %dict_find_body643.i, %dict_find_body643.lr.ph.i
  %dict_find_next_result662.i.lcssa.ph = phi i32 [ undef, %dict_find_body643.lr.ph.i ], [ %dict_find_next_result662.i.1, %dict_find_body643.i ]
  %dict_find_next66424172421.i.unr = phi i32 [ 0, %dict_find_body643.lr.ph.i ], [ %dict_find_next664.i.1, %dict_find_body643.i ]
  %dict_find_next_result66224182420.i.unr = phi i32 [ -1, %dict_find_body643.lr.ph.i ], [ %dict_find_next_result662.i.1, %dict_find_body643.i ]
  %lcmp.mod23.not = icmp eq i32 %xtraiter22, 0
  br i1 %lcmp.mod23.not, label %dict_find_after644.i, label %dict_find_body643.i.epil

dict_find_body643.i.epil:                         ; preds = %dict_find_after644.i.loopexit.unr-lcssa
  %dict_find_not_found_yet649.i.epil = icmp eq i32 %dict_find_next_result66224182420.i.unr, -1
  %47 = sext i32 %dict_find_next66424172421.i.unr to i64
  %dict_key_value_ptr652.i.epil = getelementptr inbounds double, ptr %dict_key_values_base651.i, i64 %47
  %dict_key_value653.i.epil = load double, ptr %dict_key_value_ptr652.i.epil, align 8
  %dict_key_tag_ptr656.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base655.i, i64 %47
  %dict_key_tag657.i.epil = load i32, ptr %dict_key_tag_ptr656.i.epil, align 4
  %value_tag_eq658.i.epil = icmp eq i32 %dict_key_tag657.i.epil, 0
  %value_eq659.i.epil = fcmp oeq double %dict_key_value653.i.epil, 2.000000e+00
  %runtime_eq660.i.epil = and i1 %value_eq659.i.epil, %value_tag_eq658.i.epil
  %dict_find_should_store661.i.epil = and i1 %dict_find_not_found_yet649.i.epil, %runtime_eq660.i.epil
  %dict_find_next_result662.i.epil = select i1 %dict_find_should_store661.i.epil, i32 %dict_find_next66424172421.i.unr, i32 %dict_find_next_result66224182420.i.unr
  br label %dict_find_after644.i

dict_find_after644.i:                             ; preds = %dict_find_body643.i.epil, %dict_find_after644.i.loopexit.unr-lcssa, %dict_find_after580.i
  %dict_find_next_result6622418.lcssa.i = phi i32 [ -1, %dict_find_after580.i ], [ %dict_find_next_result662.i.lcssa.ph, %dict_find_after644.i.loopexit.unr-lcssa ], [ %dict_find_next_result662.i.epil, %dict_find_body643.i.epil ]
  %48 = sext i32 %dict_find_next_result6622418.lcssa.i to i64
  %dict_value_ptr668.i = getelementptr inbounds double, ptr %dict_values_base603.i, i64 %48
  %dict_value672.i = load double, ptr %dict_value_ptr668.i, align 8
  %fadd.i = fadd double %dict_value608.i, %dict_value672.i
  %list_store_id723.i = fptoui double %fadd.i to i32
  %49 = sext i32 %list_store_id723.i to i64
  %list_value_base_slot724.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %49
  %list_value_base725.i = load ptr, ptr %list_value_base_slot724.i, align 8
  %list_value_ptr726.i = getelementptr inbounds double, ptr %list_value_base725.i, i64 %3
  %list_tag_base_slot727.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %49
  %list_tag_base728.i = load ptr, ptr %list_tag_base_slot727.i, align 8
  %list_tag_ptr729.i = getelementptr inbounds i32, ptr %list_tag_base728.i, i64 %3
  store double 3.000000e+00, ptr %list_value_ptr726.i, align 8
  store i32 0, ptr %list_tag_ptr729.i, align 4
  br i1 %dict_find_keep_going5822412.not.i, label %dict_find_after760.i, label %dict_find_body759.lr.ph.i

dict_find_body759.lr.ph.i:                        ; preds = %dict_find_after644.i
  %dict_key_values_base767.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base771.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %xtraiter27 = and i32 %dict_len575.i, 1
  %50 = icmp eq i32 %dict_len575.i, 1
  br i1 %50, label %dict_find_after760.i.loopexit.unr-lcssa, label %dict_find_body759.lr.ph.i.new

dict_find_body759.lr.ph.i.new:                    ; preds = %dict_find_body759.lr.ph.i
  %unroll_iter30 = and i32 %dict_len575.i, -2
  br label %dict_find_body759.i

dict_find_body759.i:                              ; preds = %dict_find_body759.i, %dict_find_body759.lr.ph.i.new
  %dict_find_next78024242428.i = phi i32 [ 0, %dict_find_body759.lr.ph.i.new ], [ %dict_find_next780.i.1, %dict_find_body759.i ]
  %dict_find_next_result77824252427.i = phi i32 [ -1, %dict_find_body759.lr.ph.i.new ], [ %dict_find_next_result778.i.1, %dict_find_body759.i ]
  %niter31 = phi i32 [ 0, %dict_find_body759.lr.ph.i.new ], [ %niter31.next.1, %dict_find_body759.i ]
  %dict_find_not_found_yet765.i = icmp eq i32 %dict_find_next_result77824252427.i, -1
  %51 = sext i32 %dict_find_next78024242428.i to i64
  %dict_key_value_ptr768.i = getelementptr inbounds double, ptr %dict_key_values_base767.i, i64 %51
  %dict_key_value769.i = load double, ptr %dict_key_value_ptr768.i, align 8
  %dict_key_tag_ptr772.i = getelementptr inbounds i32, ptr %dict_key_tags_base771.i, i64 %51
  %dict_key_tag773.i = load i32, ptr %dict_key_tag_ptr772.i, align 4
  %value_tag_eq774.i = icmp eq i32 %dict_key_tag773.i, 0
  %value_eq775.i = fcmp oeq double %dict_key_value769.i, 2.000000e+00
  %runtime_eq776.i = and i1 %value_eq775.i, %value_tag_eq774.i
  %dict_find_should_store777.i = and i1 %dict_find_not_found_yet765.i, %runtime_eq776.i
  %dict_find_next_result778.i = select i1 %dict_find_should_store777.i, i32 %dict_find_next78024242428.i, i32 %dict_find_next_result77824252427.i
  %dict_find_next780.i = or disjoint i32 %dict_find_next78024242428.i, 1
  %dict_find_not_found_yet765.i.1 = icmp eq i32 %dict_find_next_result778.i, -1
  %52 = sext i32 %dict_find_next780.i to i64
  %dict_key_value_ptr768.i.1 = getelementptr inbounds double, ptr %dict_key_values_base767.i, i64 %52
  %dict_key_value769.i.1 = load double, ptr %dict_key_value_ptr768.i.1, align 8
  %dict_key_tag_ptr772.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base771.i, i64 %52
  %dict_key_tag773.i.1 = load i32, ptr %dict_key_tag_ptr772.i.1, align 4
  %value_tag_eq774.i.1 = icmp eq i32 %dict_key_tag773.i.1, 0
  %value_eq775.i.1 = fcmp oeq double %dict_key_value769.i.1, 2.000000e+00
  %runtime_eq776.i.1 = and i1 %value_eq775.i.1, %value_tag_eq774.i.1
  %dict_find_should_store777.i.1 = and i1 %dict_find_not_found_yet765.i.1, %runtime_eq776.i.1
  %dict_find_next_result778.i.1 = select i1 %dict_find_should_store777.i.1, i32 %dict_find_next780.i, i32 %dict_find_next_result778.i
  %dict_find_next780.i.1 = add nuw i32 %dict_find_next78024242428.i, 2
  %niter31.next.1 = add i32 %niter31, 2
  %niter31.ncmp.1.not = icmp eq i32 %niter31.next.1, %unroll_iter30
  br i1 %niter31.ncmp.1.not, label %dict_find_after760.i.loopexit.unr-lcssa, label %dict_find_body759.i

dict_find_after760.i.loopexit.unr-lcssa:          ; preds = %dict_find_body759.i, %dict_find_body759.lr.ph.i
  %dict_find_next_result778.i.lcssa.ph = phi i32 [ undef, %dict_find_body759.lr.ph.i ], [ %dict_find_next_result778.i.1, %dict_find_body759.i ]
  %dict_find_next78024242428.i.unr = phi i32 [ 0, %dict_find_body759.lr.ph.i ], [ %dict_find_next780.i.1, %dict_find_body759.i ]
  %dict_find_next_result77824252427.i.unr = phi i32 [ -1, %dict_find_body759.lr.ph.i ], [ %dict_find_next_result778.i.1, %dict_find_body759.i ]
  %lcmp.mod28.not = icmp eq i32 %xtraiter27, 0
  br i1 %lcmp.mod28.not, label %dict_find_after760.i, label %dict_find_body759.i.epil

dict_find_body759.i.epil:                         ; preds = %dict_find_after760.i.loopexit.unr-lcssa
  %dict_find_not_found_yet765.i.epil = icmp eq i32 %dict_find_next_result77824252427.i.unr, -1
  %53 = sext i32 %dict_find_next78024242428.i.unr to i64
  %dict_key_value_ptr768.i.epil = getelementptr inbounds double, ptr %dict_key_values_base767.i, i64 %53
  %dict_key_value769.i.epil = load double, ptr %dict_key_value_ptr768.i.epil, align 8
  %dict_key_tag_ptr772.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base771.i, i64 %53
  %dict_key_tag773.i.epil = load i32, ptr %dict_key_tag_ptr772.i.epil, align 4
  %value_tag_eq774.i.epil = icmp eq i32 %dict_key_tag773.i.epil, 0
  %value_eq775.i.epil = fcmp oeq double %dict_key_value769.i.epil, 2.000000e+00
  %runtime_eq776.i.epil = and i1 %value_eq775.i.epil, %value_tag_eq774.i.epil
  %dict_find_should_store777.i.epil = and i1 %dict_find_not_found_yet765.i.epil, %runtime_eq776.i.epil
  %dict_find_next_result778.i.epil = select i1 %dict_find_should_store777.i.epil, i32 %dict_find_next78024242428.i.unr, i32 %dict_find_next_result77824252427.i.unr
  br label %dict_find_after760.i

dict_find_after760.i:                             ; preds = %dict_find_body759.i.epil, %dict_find_after760.i.loopexit.unr-lcssa, %dict_find_after644.i
  %dict_find_next_result7782425.lcssa.i = phi i32 [ -1, %dict_find_after644.i ], [ %dict_find_next_result778.i.lcssa.ph, %dict_find_after760.i.loopexit.unr-lcssa ], [ %dict_find_next_result778.i.epil, %dict_find_body759.i.epil ]
  %54 = sext i32 %dict_find_next_result7782425.lcssa.i to i64
  %dict_value_ptr784.i = getelementptr inbounds double, ptr %dict_values_base603.i, i64 %54
  %dict_value_tag_ptr787.i = getelementptr inbounds i32, ptr %dict_value_tags_base606.i, i64 %54
  %dict_value788.i = load double, ptr %dict_value_ptr784.i, align 8
  %dict_value_tag789.i = load i32, ptr %dict_value_tag_ptr787.i, align 4
  switch i32 %dict_value_tag789.i, label %print_number805.i [
    i32 1, label %print_bool800.i
    i32 5, label %print_list802.i
    i32 7, label %print_tuple803.i
    i32 6, label %print_dict804.i
    i32 4, label %print_string801.i
  ]

print_bool800.i:                                  ; preds = %dict_find_after760.i
  %bool_true816.i = fcmp ueq double %dict_value788.i, 0.000000e+00
  br i1 %bool_true816.i, label %print_false818.i, label %print_true817.i

print_string801.i:                                ; preds = %dict_find_after760.i
  %string_id821.i = fptoui double %dict_value788.i to i32
  switch i32 %string_id821.i, label %print_after806.i [
    i32 0, label %print_string_0823.i
    i32 1, label %print_string_1824.i
  ]

print_list802.i:                                  ; preds = %dict_find_after760.i
  %putchar2319.i = tail call i32 @putchar(i32 91)
  %list_len_id828.i = fptoui double %dict_value788.i to i32
  %55 = sext i32 %list_len_id828.i to i64
  %list_length_ptr829.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %55
  %list_len830.i = load i32, ptr %list_length_ptr829.i, align 4
  %print_list_keep_going8362435.not.i = icmp eq i32 %list_len830.i, 0
  br i1 %print_list_keep_going8362435.not.i, label %print_list_after834.i, label %print_list_body833.lr.ph.i

print_list_body833.lr.ph.i:                       ; preds = %print_list802.i
  %list_value_base_slot843.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %55
  %list_value_base844.peel.i = load ptr, ptr %list_value_base_slot843.i, align 8
  %list_value849.peel.i = load double, ptr %list_value_base844.peel.i, align 8
  %print_inline_number_call851.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value849.peel.i)
  %print_list_keep_going836.peel.not.i = icmp eq i32 %list_len830.i, 1
  br i1 %print_list_keep_going836.peel.not.i, label %print_list_after834.i, label %print_list_body833.i

print_tuple803.i:                                 ; preds = %dict_find_after760.i
  %putchar2315.i = tail call i32 @putchar(i32 40)
  %list_len_id856.i = fptoui double %dict_value788.i to i32
  %56 = sext i32 %list_len_id856.i to i64
  %list_length_ptr857.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %56
  %list_len858.i = load i32, ptr %list_length_ptr857.i, align 4
  %cond2514.i = icmp eq i32 %list_len858.i, 0
  br i1 %cond2514.i, label %print_tuple_close883.i, label %print_list_body861.lr.ph.i

print_list_body861.lr.ph.i:                       ; preds = %print_tuple803.i
  %list_value_base_slot871.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %56
  %list_value_base872.peel.i = load ptr, ptr %list_value_base_slot871.i, align 8
  %list_value877.peel.i = load double, ptr %list_value_base872.peel.i, align 8
  %print_inline_number_call879.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value877.peel.i)
  %cond2515.i = icmp eq i32 %list_len858.i, 1
  br i1 %cond2515.i, label %print_tuple_single_comma882.i, label %print_list_body861.i

print_dict804.i:                                  ; preds = %dict_find_after760.i
  %putchar2312.i = tail call i32 @putchar(i32 123)
  %dict_len_id888.i = fptoui double %dict_value788.i to i32
  %57 = sext i32 %dict_len_id888.i to i64
  %dict_length_ptr889.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %57
  %dict_len890.i = load i32, ptr %dict_length_ptr889.i, align 4
  %print_dict_keep_going8972431.not.i = icmp eq i32 %dict_len890.i, 0
  br i1 %print_dict_keep_going8972431.not.i, label %print_dict_after895.i, label %print_dict_body894.lr.ph.i

print_dict_body894.lr.ph.i:                       ; preds = %print_dict804.i
  %dict_key_values_slot903.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %57
  %dict_values_slot911.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %57
  %dict_key_values_base904.peel.i = load ptr, ptr %dict_key_values_slot903.i, align 8
  %print_dict_key906.peel.i = load double, ptr %dict_key_values_base904.peel.i, align 8
  %dict_values_base912.peel.i = load ptr, ptr %dict_values_slot911.i, align 8
  %print_dict_value914.peel.i = load double, ptr %dict_values_base912.peel.i, align 8
  %print_inline_number_call919.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key906.peel.i)
  %print_dict_colon920.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call921.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value914.peel.i)
  %print_dict_keep_going897.peel.not.i = icmp eq i32 %dict_len890.i, 1
  br i1 %print_dict_keep_going897.peel.not.i, label %print_dict_after895.i, label %print_dict_body894.i

print_number805.i:                                ; preds = %dict_find_after760.i
  %print_number_call925.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value788.i)
  br label %print_after806.i

print_after806.i:                                 ; preds = %print_dict_after895.i, %print_tuple_close883.i, %print_list_after834.i, %print_string_1824.i, %print_string_0823.i, %print_false818.i, %print_true817.i, %print_number805.i, %print_string801.i
  %dict_len961.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going9682439.not.i = icmp eq i32 %dict_len961.i, 0
  br i1 %dict_find_keep_going9682439.not.i, label %dict_find_after966.i, label %dict_find_body965.lr.ph.i

dict_find_body965.lr.ph.i:                        ; preds = %print_after806.i
  %dict_key_values_base973.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base977.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %xtraiter32 = and i32 %dict_len961.i, 1
  %58 = icmp eq i32 %dict_len961.i, 1
  br i1 %58, label %dict_find_after966.i.loopexit.unr-lcssa, label %dict_find_body965.lr.ph.i.new

dict_find_body965.lr.ph.i.new:                    ; preds = %dict_find_body965.lr.ph.i
  %unroll_iter35 = and i32 %dict_len961.i, -2
  br label %dict_find_body965.i

print_true817.i:                                  ; preds = %print_bool800.i
  %puts2323.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %print_after806.i

print_false818.i:                                 ; preds = %print_bool800.i
  %puts2322.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %print_after806.i

print_string_0823.i:                              ; preds = %print_string801.i
  %puts2311.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %print_after806.i

print_string_1824.i:                              ; preds = %print_string801.i
  %puts2310.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after806.i

print_list_body833.i:                             ; preds = %print_list_body833.lr.ph.i, %print_list_body833.i
  %storemerge23202436.i = phi i32 [ %print_list_next853.i, %print_list_body833.i ], [ 1, %print_list_body833.lr.ph.i ]
  %print_list_comma_call841.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base844.i = load ptr, ptr %list_value_base_slot843.i, align 8
  %59 = sext i32 %storemerge23202436.i to i64
  %list_value_ptr845.i = getelementptr inbounds double, ptr %list_value_base844.i, i64 %59
  %list_value849.i = load double, ptr %list_value_ptr845.i, align 8
  %print_inline_number_call851.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value849.i)
  %print_list_next853.i = add nuw i32 %storemerge23202436.i, 1
  %print_list_keep_going836.i = icmp ult i32 %print_list_next853.i, %list_len830.i
  br i1 %print_list_keep_going836.i, label %print_list_body833.i, label %print_list_after834.i, !llvm.loop !7

print_list_after834.i:                            ; preds = %print_list_body833.i, %print_list_body833.lr.ph.i, %print_list802.i
  %puts2321.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %print_after806.i

print_list_body861.i:                             ; preds = %print_list_body861.lr.ph.i, %print_list_body861.i
  %storemerge23162434.i = phi i32 [ %print_list_next881.i, %print_list_body861.i ], [ 1, %print_list_body861.lr.ph.i ]
  %print_list_comma_call869.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base872.i = load ptr, ptr %list_value_base_slot871.i, align 8
  %60 = sext i32 %storemerge23162434.i to i64
  %list_value_ptr873.i = getelementptr inbounds double, ptr %list_value_base872.i, i64 %60
  %list_value877.i = load double, ptr %list_value_ptr873.i, align 8
  %print_inline_number_call879.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value877.i)
  %print_list_next881.i = add nuw i32 %storemerge23162434.i, 1
  %print_list_keep_going864.i = icmp ult i32 %print_list_next881.i, %list_len858.i
  br i1 %print_list_keep_going864.i, label %print_list_body861.i, label %print_tuple_close883.i, !llvm.loop !8

print_tuple_single_comma882.i:                    ; preds = %print_list_body861.lr.ph.i
  %putchar2317.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close883.i

print_tuple_close883.i:                           ; preds = %print_list_body861.i, %print_tuple_single_comma882.i, %print_tuple803.i
  %puts2318.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %print_after806.i

print_dict_body894.i:                             ; preds = %print_dict_body894.lr.ph.i, %print_dict_body894.i
  %storemerge23132432.i = phi i32 [ %print_dict_next923.i, %print_dict_body894.i ], [ 1, %print_dict_body894.lr.ph.i ]
  %print_dict_comma_call902.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_base904.i = load ptr, ptr %dict_key_values_slot903.i, align 8
  %61 = sext i32 %storemerge23132432.i to i64
  %dict_key_value_ptr905.i = getelementptr inbounds double, ptr %dict_key_values_base904.i, i64 %61
  %print_dict_key906.i = load double, ptr %dict_key_value_ptr905.i, align 8
  %dict_values_base912.i = load ptr, ptr %dict_values_slot911.i, align 8
  %dict_value_ptr913.i = getelementptr inbounds double, ptr %dict_values_base912.i, i64 %61
  %print_dict_value914.i = load double, ptr %dict_value_ptr913.i, align 8
  %print_inline_number_call919.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key906.i)
  %print_dict_colon920.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call921.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value914.i)
  %print_dict_next923.i = add nuw i32 %storemerge23132432.i, 1
  %print_dict_keep_going897.i = icmp ult i32 %print_dict_next923.i, %dict_len890.i
  br i1 %print_dict_keep_going897.i, label %print_dict_body894.i, label %print_dict_after895.i, !llvm.loop !9

print_dict_after895.i:                            ; preds = %print_dict_body894.i, %print_dict_body894.lr.ph.i, %print_dict804.i
  %puts2314.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %print_after806.i

dict_find_body965.i:                              ; preds = %dict_find_body965.i, %dict_find_body965.lr.ph.i.new
  %dict_find_next98624372441.i = phi i32 [ 0, %dict_find_body965.lr.ph.i.new ], [ %dict_find_next986.i.1, %dict_find_body965.i ]
  %dict_find_next_result98424382440.i = phi i32 [ -1, %dict_find_body965.lr.ph.i.new ], [ %dict_find_next_result984.i.1, %dict_find_body965.i ]
  %niter36 = phi i32 [ 0, %dict_find_body965.lr.ph.i.new ], [ %niter36.next.1, %dict_find_body965.i ]
  %dict_find_not_found_yet971.i = icmp eq i32 %dict_find_next_result98424382440.i, -1
  %62 = sext i32 %dict_find_next98624372441.i to i64
  %dict_key_value_ptr974.i = getelementptr inbounds double, ptr %dict_key_values_base973.i, i64 %62
  %dict_key_value975.i = load double, ptr %dict_key_value_ptr974.i, align 8
  %dict_key_tag_ptr978.i = getelementptr inbounds i32, ptr %dict_key_tags_base977.i, i64 %62
  %dict_key_tag979.i = load i32, ptr %dict_key_tag_ptr978.i, align 4
  %value_tag_eq980.i = icmp eq i32 %dict_key_tag979.i, 0
  %value_eq981.i = fcmp oeq double %dict_key_value975.i, 3.000000e+00
  %runtime_eq982.i = and i1 %value_eq981.i, %value_tag_eq980.i
  %dict_find_should_store983.i = and i1 %dict_find_not_found_yet971.i, %runtime_eq982.i
  %dict_find_next_result984.i = select i1 %dict_find_should_store983.i, i32 %dict_find_next98624372441.i, i32 %dict_find_next_result98424382440.i
  %dict_find_next986.i = or disjoint i32 %dict_find_next98624372441.i, 1
  %dict_find_not_found_yet971.i.1 = icmp eq i32 %dict_find_next_result984.i, -1
  %63 = sext i32 %dict_find_next986.i to i64
  %dict_key_value_ptr974.i.1 = getelementptr inbounds double, ptr %dict_key_values_base973.i, i64 %63
  %dict_key_value975.i.1 = load double, ptr %dict_key_value_ptr974.i.1, align 8
  %dict_key_tag_ptr978.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base977.i, i64 %63
  %dict_key_tag979.i.1 = load i32, ptr %dict_key_tag_ptr978.i.1, align 4
  %value_tag_eq980.i.1 = icmp eq i32 %dict_key_tag979.i.1, 0
  %value_eq981.i.1 = fcmp oeq double %dict_key_value975.i.1, 3.000000e+00
  %runtime_eq982.i.1 = and i1 %value_eq981.i.1, %value_tag_eq980.i.1
  %dict_find_should_store983.i.1 = and i1 %dict_find_not_found_yet971.i.1, %runtime_eq982.i.1
  %dict_find_next_result984.i.1 = select i1 %dict_find_should_store983.i.1, i32 %dict_find_next986.i, i32 %dict_find_next_result984.i
  %dict_find_next986.i.1 = add nuw i32 %dict_find_next98624372441.i, 2
  %niter36.next.1 = add i32 %niter36, 2
  %niter36.ncmp.1.not = icmp eq i32 %niter36.next.1, %unroll_iter35
  br i1 %niter36.ncmp.1.not, label %dict_find_after966.i.loopexit.unr-lcssa, label %dict_find_body965.i

dict_find_after966.i.loopexit.unr-lcssa:          ; preds = %dict_find_body965.i, %dict_find_body965.lr.ph.i
  %dict_find_next_result984.i.lcssa.ph = phi i32 [ undef, %dict_find_body965.lr.ph.i ], [ %dict_find_next_result984.i.1, %dict_find_body965.i ]
  %dict_find_next98624372441.i.unr = phi i32 [ 0, %dict_find_body965.lr.ph.i ], [ %dict_find_next986.i.1, %dict_find_body965.i ]
  %dict_find_next_result98424382440.i.unr = phi i32 [ -1, %dict_find_body965.lr.ph.i ], [ %dict_find_next_result984.i.1, %dict_find_body965.i ]
  %lcmp.mod33.not = icmp eq i32 %xtraiter32, 0
  br i1 %lcmp.mod33.not, label %dict_find_after966.i, label %dict_find_body965.i.epil

dict_find_body965.i.epil:                         ; preds = %dict_find_after966.i.loopexit.unr-lcssa
  %dict_find_not_found_yet971.i.epil = icmp eq i32 %dict_find_next_result98424382440.i.unr, -1
  %64 = sext i32 %dict_find_next98624372441.i.unr to i64
  %dict_key_value_ptr974.i.epil = getelementptr inbounds double, ptr %dict_key_values_base973.i, i64 %64
  %dict_key_value975.i.epil = load double, ptr %dict_key_value_ptr974.i.epil, align 8
  %dict_key_tag_ptr978.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base977.i, i64 %64
  %dict_key_tag979.i.epil = load i32, ptr %dict_key_tag_ptr978.i.epil, align 4
  %value_tag_eq980.i.epil = icmp eq i32 %dict_key_tag979.i.epil, 0
  %value_eq981.i.epil = fcmp oeq double %dict_key_value975.i.epil, 3.000000e+00
  %runtime_eq982.i.epil = and i1 %value_eq981.i.epil, %value_tag_eq980.i.epil
  %dict_find_should_store983.i.epil = and i1 %dict_find_not_found_yet971.i.epil, %runtime_eq982.i.epil
  %dict_find_next_result984.i.epil = select i1 %dict_find_should_store983.i.epil, i32 %dict_find_next98624372441.i.unr, i32 %dict_find_next_result98424382440.i.unr
  br label %dict_find_after966.i

dict_find_after966.i:                             ; preds = %dict_find_body965.i.epil, %dict_find_after966.i.loopexit.unr-lcssa, %print_after806.i
  %dict_find_next_result9842438.lcssa.i = phi i32 [ -1, %print_after806.i ], [ %dict_find_next_result984.i.lcssa.ph, %dict_find_after966.i.loopexit.unr-lcssa ], [ %dict_find_next_result984.i.epil, %dict_find_body965.i.epil ]
  %dict_values_base989.i = load ptr, ptr %dict_values_slot.i, align 8
  %65 = sext i32 %dict_find_next_result9842438.lcssa.i to i64
  %dict_value_ptr990.i = getelementptr inbounds double, ptr %dict_values_base989.i, i64 %65
  %dict_value_tags_base992.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr993.i = getelementptr inbounds i32, ptr %dict_value_tags_base992.i, i64 %65
  %dict_value994.i = load double, ptr %dict_value_ptr990.i, align 8
  %dict_value_tag995.i = load i32, ptr %dict_value_tag_ptr993.i, align 4
  switch i32 %dict_value_tag995.i, label %print_number1011.i [
    i32 1, label %print_bool1006.i
    i32 5, label %print_list1008.i
    i32 7, label %print_tuple1009.i
    i32 6, label %print_dict1010.i
    i32 4, label %print_string1007.i
  ]

print_bool1006.i:                                 ; preds = %dict_find_after966.i
  %bool_true1022.i = fcmp ueq double %dict_value994.i, 0.000000e+00
  br i1 %bool_true1022.i, label %print_false1024.i, label %print_true1023.i

print_string1007.i:                               ; preds = %dict_find_after966.i
  %string_id1027.i = fptoui double %dict_value994.i to i32
  switch i32 %string_id1027.i, label %print_after1012.i [
    i32 0, label %print_string_01029.i
    i32 1, label %print_string_11030.i
  ]

print_list1008.i:                                 ; preds = %dict_find_after966.i
  %putchar2333.i = tail call i32 @putchar(i32 91)
  %list_len_id1034.i = fptoui double %dict_value994.i to i32
  %66 = sext i32 %list_len_id1034.i to i64
  %list_length_ptr1035.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %66
  %list_len1036.i = load i32, ptr %list_length_ptr1035.i, align 4
  %print_list_keep_going10422448.not.i = icmp eq i32 %list_len1036.i, 0
  br i1 %print_list_keep_going10422448.not.i, label %print_list_after1040.i, label %print_list_body1039.lr.ph.i

print_list_body1039.lr.ph.i:                      ; preds = %print_list1008.i
  %list_value_base_slot1049.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %66
  %list_value_base1050.peel.i = load ptr, ptr %list_value_base_slot1049.i, align 8
  %list_value1055.peel.i = load double, ptr %list_value_base1050.peel.i, align 8
  %print_inline_number_call1057.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1055.peel.i)
  %print_list_keep_going1042.peel.not.i = icmp eq i32 %list_len1036.i, 1
  br i1 %print_list_keep_going1042.peel.not.i, label %print_list_after1040.i, label %print_list_body1039.i

print_tuple1009.i:                                ; preds = %dict_find_after966.i
  %putchar2329.i = tail call i32 @putchar(i32 40)
  %list_len_id1062.i = fptoui double %dict_value994.i to i32
  %67 = sext i32 %list_len_id1062.i to i64
  %list_length_ptr1063.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %67
  %list_len1064.i = load i32, ptr %list_length_ptr1063.i, align 4
  %cond2516.i = icmp eq i32 %list_len1064.i, 0
  br i1 %cond2516.i, label %print_tuple_close1089.i, label %print_list_body1067.lr.ph.i

print_list_body1067.lr.ph.i:                      ; preds = %print_tuple1009.i
  %list_value_base_slot1077.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %67
  %list_value_base1078.peel.i = load ptr, ptr %list_value_base_slot1077.i, align 8
  %list_value1083.peel.i = load double, ptr %list_value_base1078.peel.i, align 8
  %print_inline_number_call1085.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1083.peel.i)
  %cond2517.i = icmp eq i32 %list_len1064.i, 1
  br i1 %cond2517.i, label %print_tuple_single_comma1088.i, label %print_list_body1067.i

print_dict1010.i:                                 ; preds = %dict_find_after966.i
  %putchar2326.i = tail call i32 @putchar(i32 123)
  %dict_len_id1094.i = fptoui double %dict_value994.i to i32
  %68 = sext i32 %dict_len_id1094.i to i64
  %dict_length_ptr1095.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %68
  %dict_len1096.i = load i32, ptr %dict_length_ptr1095.i, align 4
  %print_dict_keep_going11032444.not.i = icmp eq i32 %dict_len1096.i, 0
  br i1 %print_dict_keep_going11032444.not.i, label %print_dict_after1101.i, label %print_dict_body1100.lr.ph.i

print_dict_body1100.lr.ph.i:                      ; preds = %print_dict1010.i
  %dict_key_values_slot1109.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %68
  %dict_values_slot1117.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %68
  %dict_key_values_base1110.peel.i = load ptr, ptr %dict_key_values_slot1109.i, align 8
  %print_dict_key1112.peel.i = load double, ptr %dict_key_values_base1110.peel.i, align 8
  %dict_values_base1118.peel.i = load ptr, ptr %dict_values_slot1117.i, align 8
  %print_dict_value1120.peel.i = load double, ptr %dict_values_base1118.peel.i, align 8
  %print_inline_number_call1125.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1112.peel.i)
  %print_dict_colon1126.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1127.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1120.peel.i)
  %print_dict_keep_going1103.peel.not.i = icmp eq i32 %dict_len1096.i, 1
  br i1 %print_dict_keep_going1103.peel.not.i, label %print_dict_after1101.i, label %print_dict_body1100.i

print_number1011.i:                               ; preds = %dict_find_after966.i
  %print_number_call1131.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value994.i)
  br label %print_after1012.i

print_after1012.i:                                ; preds = %print_dict_after1101.i, %print_tuple_close1089.i, %print_list_after1040.i, %print_string_11030.i, %print_string_01029.i, %print_false1024.i, %print_true1023.i, %print_number1011.i, %print_string1007.i
  %dict_len1156.i = load i32, ptr %dict_length_ptr.i, align 4
  %len_f64.i = uitofp i32 %dict_len1156.i to double
  %print_number_call1292.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %len_f64.i)
  %putchar2338.i = tail call i32 @putchar(i32 123)
  %dict_len1405.i = load i32, ptr %dict_length_ptr.i, align 4
  %print_dict_keep_going14122450.not.i = icmp eq i32 %dict_len1405.i, 0
  br i1 %print_dict_keep_going14122450.not.i, label %print_dict_after1410.i, label %print_dict_body1409.lr.ph.i

print_dict_body1409.lr.ph.i:                      ; preds = %print_after1012.i
  %dict_key_values_base1419.peel.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %print_dict_key1421.peel.i = load double, ptr %dict_key_values_base1419.peel.i, align 8
  %dict_values_base1427.peel.i = load ptr, ptr %dict_values_slot.i, align 8
  %print_dict_value1429.peel.i = load double, ptr %dict_values_base1427.peel.i, align 8
  %print_inline_number_call1434.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1421.peel.i)
  %print_dict_colon1435.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1436.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1429.peel.i)
  %print_dict_keep_going1412.peel.not.i = icmp eq i32 %dict_len1405.i, 1
  br i1 %print_dict_keep_going1412.peel.not.i, label %print_dict_after1410.i, label %print_dict_body1409.i

print_true1023.i:                                 ; preds = %print_bool1006.i
  %puts2337.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %print_after1012.i

print_false1024.i:                                ; preds = %print_bool1006.i
  %puts2336.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %print_after1012.i

print_string_01029.i:                             ; preds = %print_string1007.i
  %puts2325.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %print_after1012.i

print_string_11030.i:                             ; preds = %print_string1007.i
  %puts2324.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after1012.i

print_list_body1039.i:                            ; preds = %print_list_body1039.lr.ph.i, %print_list_body1039.i
  %storemerge23342449.i = phi i32 [ %print_list_next1059.i, %print_list_body1039.i ], [ 1, %print_list_body1039.lr.ph.i ]
  %print_list_comma_call1047.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base1050.i = load ptr, ptr %list_value_base_slot1049.i, align 8
  %69 = sext i32 %storemerge23342449.i to i64
  %list_value_ptr1051.i = getelementptr inbounds double, ptr %list_value_base1050.i, i64 %69
  %list_value1055.i = load double, ptr %list_value_ptr1051.i, align 8
  %print_inline_number_call1057.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1055.i)
  %print_list_next1059.i = add nuw i32 %storemerge23342449.i, 1
  %print_list_keep_going1042.i = icmp ult i32 %print_list_next1059.i, %list_len1036.i
  br i1 %print_list_keep_going1042.i, label %print_list_body1039.i, label %print_list_after1040.i, !llvm.loop !10

print_list_after1040.i:                           ; preds = %print_list_body1039.i, %print_list_body1039.lr.ph.i, %print_list1008.i
  %puts2335.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %print_after1012.i

print_list_body1067.i:                            ; preds = %print_list_body1067.lr.ph.i, %print_list_body1067.i
  %storemerge23302447.i = phi i32 [ %print_list_next1087.i, %print_list_body1067.i ], [ 1, %print_list_body1067.lr.ph.i ]
  %print_list_comma_call1075.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base1078.i = load ptr, ptr %list_value_base_slot1077.i, align 8
  %70 = sext i32 %storemerge23302447.i to i64
  %list_value_ptr1079.i = getelementptr inbounds double, ptr %list_value_base1078.i, i64 %70
  %list_value1083.i = load double, ptr %list_value_ptr1079.i, align 8
  %print_inline_number_call1085.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1083.i)
  %print_list_next1087.i = add nuw i32 %storemerge23302447.i, 1
  %print_list_keep_going1070.i = icmp ult i32 %print_list_next1087.i, %list_len1064.i
  br i1 %print_list_keep_going1070.i, label %print_list_body1067.i, label %print_tuple_close1089.i, !llvm.loop !11

print_tuple_single_comma1088.i:                   ; preds = %print_list_body1067.lr.ph.i
  %putchar2331.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1089.i

print_tuple_close1089.i:                          ; preds = %print_list_body1067.i, %print_tuple_single_comma1088.i, %print_tuple1009.i
  %puts2332.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %print_after1012.i

print_dict_body1100.i:                            ; preds = %print_dict_body1100.lr.ph.i, %print_dict_body1100.i
  %storemerge23272445.i = phi i32 [ %print_dict_next1129.i, %print_dict_body1100.i ], [ 1, %print_dict_body1100.lr.ph.i ]
  %print_dict_comma_call1108.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_base1110.i = load ptr, ptr %dict_key_values_slot1109.i, align 8
  %71 = sext i32 %storemerge23272445.i to i64
  %dict_key_value_ptr1111.i = getelementptr inbounds double, ptr %dict_key_values_base1110.i, i64 %71
  %print_dict_key1112.i = load double, ptr %dict_key_value_ptr1111.i, align 8
  %dict_values_base1118.i = load ptr, ptr %dict_values_slot1117.i, align 8
  %dict_value_ptr1119.i = getelementptr inbounds double, ptr %dict_values_base1118.i, i64 %71
  %print_dict_value1120.i = load double, ptr %dict_value_ptr1119.i, align 8
  %print_inline_number_call1125.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1112.i)
  %print_dict_colon1126.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1127.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1120.i)
  %print_dict_next1129.i = add nuw i32 %storemerge23272445.i, 1
  %print_dict_keep_going1103.i = icmp ult i32 %print_dict_next1129.i, %dict_len1096.i
  br i1 %print_dict_keep_going1103.i, label %print_dict_body1100.i, label %print_dict_after1101.i, !llvm.loop !12

print_dict_after1101.i:                           ; preds = %print_dict_body1100.i, %print_dict_body1100.lr.ph.i, %print_dict1010.i
  %puts2328.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %print_after1012.i

print_dict_body1409.i:                            ; preds = %print_dict_body1409.lr.ph.i, %print_dict_body1409.i
  %storemerge23392451.i = phi i32 [ %print_dict_next1438.i, %print_dict_body1409.i ], [ 1, %print_dict_body1409.lr.ph.i ]
  %print_dict_comma_call1417.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_base1419.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %72 = sext i32 %storemerge23392451.i to i64
  %dict_key_value_ptr1420.i = getelementptr inbounds double, ptr %dict_key_values_base1419.i, i64 %72
  %print_dict_key1421.i = load double, ptr %dict_key_value_ptr1420.i, align 8
  %dict_values_base1427.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_ptr1428.i = getelementptr inbounds double, ptr %dict_values_base1427.i, i64 %72
  %print_dict_value1429.i = load double, ptr %dict_value_ptr1428.i, align 8
  %print_inline_number_call1434.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1421.i)
  %print_dict_colon1435.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1436.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1429.i)
  %print_dict_next1438.i = add nuw i32 %storemerge23392451.i, 1
  %print_dict_keep_going1412.i = icmp ult i32 %print_dict_next1438.i, %dict_len1405.i
  br i1 %print_dict_keep_going1412.i, label %print_dict_body1409.i, label %print_dict_after1410.i, !llvm.loop !13

print_dict_after1410.i:                           ; preds = %print_dict_body1409.i, %print_dict_body1409.lr.ph.i, %print_after1012.i
  %puts2340.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  %list_id1459.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1460.i = add i32 %list_id1459.i, 1
  store i32 %next_list_id1460.i, ptr @pyib_next_list_id, align 4
  %73 = sext i32 %list_id1459.i to i64
  %list_length_ptr1461.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %73
  store i32 0, ptr %list_length_ptr1461.i, align 4
  %list_capacity_ptr1462.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %73
  store i32 8, ptr %list_capacity_ptr1462.i, align 4
  %list_values_alloc1463.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1464.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot1465.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %73
  %list_tag_base_slot1466.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %73
  store ptr %list_values_alloc1463.i, ptr %list_value_base_slot1465.i, align 8
  store ptr %list_tags_alloc1464.i, ptr %list_tag_base_slot1466.i, align 8
  %list_len1470.i = load i32, ptr %list_length_ptr1461.i, align 4
  %list_capacity1473.i = load i32, ptr %list_capacity_ptr1462.i, align 4
  %list_needs_growth1474.not.i = icmp ult i32 %list_len1470.i, %list_capacity1473.i
  br i1 %list_needs_growth1474.not.i, label %list_grow_after1476.i, label %list_grow1475.i

list_grow1475.i:                                  ; preds = %print_dict_after1410.i
  %list_capacity_doubled1477.i = shl i32 %list_capacity1473.i, 1
  %list_required_capacity1478.i = add i32 %list_len1470.i, 1
  %list_new_capacity1480.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1477.i, i32 %list_required_capacity1478.i)
  %list_value_bytes1481.i = shl i32 %list_new_capacity1480.i, 3
  %list_tag_bytes1482.i = shl i32 %list_new_capacity1480.i, 2
  %new_list_values1487.i = tail call ptr @realloc(ptr %list_values_alloc1463.i, i32 %list_value_bytes1481.i)
  %new_list_tags1488.i = tail call ptr @realloc(ptr %list_tags_alloc1464.i, i32 %list_tag_bytes1482.i)
  store ptr %new_list_values1487.i, ptr %list_value_base_slot1465.i, align 8
  store ptr %new_list_tags1488.i, ptr %list_tag_base_slot1466.i, align 8
  store i32 %list_new_capacity1480.i, ptr %list_capacity_ptr1462.i, align 4
  br label %list_grow_after1476.i

list_grow_after1476.i:                            ; preds = %list_grow1475.i, %print_dict_after1410.i
  %list_value_base1491.i = load ptr, ptr %list_value_base_slot1465.i, align 8
  %74 = sext i32 %list_len1470.i to i64
  %list_value_ptr1492.i = getelementptr inbounds double, ptr %list_value_base1491.i, i64 %74
  %list_tag_base1494.i = load ptr, ptr %list_tag_base_slot1466.i, align 8
  %list_tag_ptr1495.i = getelementptr inbounds i32, ptr %list_tag_base1494.i, i64 %74
  store double 0.000000e+00, ptr %list_value_ptr1492.i, align 8
  store i32 4, ptr %list_tag_ptr1495.i, align 4
  %list_len_inc1496.i = add i32 %list_len1470.i, 1
  store i32 %list_len_inc1496.i, ptr %list_length_ptr1461.i, align 4
  %list_capacity1502.i = load i32, ptr %list_capacity_ptr1462.i, align 4
  %list_needs_growth1503.not.i = icmp ult i32 %list_len_inc1496.i, %list_capacity1502.i
  br i1 %list_needs_growth1503.not.i, label %list_grow_after1505.i, label %list_grow1504.i

list_grow1504.i:                                  ; preds = %list_grow_after1476.i
  %list_capacity_doubled1506.i = shl i32 %list_capacity1502.i, 1
  %list_required_capacity1507.i = add i32 %list_len1470.i, 2
  %list_new_capacity1509.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1506.i, i32 %list_required_capacity1507.i)
  %list_value_bytes1510.i = shl i32 %list_new_capacity1509.i, 3
  %list_tag_bytes1511.i = shl i32 %list_new_capacity1509.i, 2
  %new_list_values1516.i = tail call ptr @realloc(ptr %list_value_base1491.i, i32 %list_value_bytes1510.i)
  %new_list_tags1517.i = tail call ptr @realloc(ptr %list_tag_base1494.i, i32 %list_tag_bytes1511.i)
  store ptr %new_list_values1516.i, ptr %list_value_base_slot1465.i, align 8
  store ptr %new_list_tags1517.i, ptr %list_tag_base_slot1466.i, align 8
  store i32 %list_new_capacity1509.i, ptr %list_capacity_ptr1462.i, align 4
  br label %list_grow_after1505.i

list_grow_after1505.i:                            ; preds = %list_grow1504.i, %list_grow_after1476.i
  %list_value_base1520.i = load ptr, ptr %list_value_base_slot1465.i, align 8
  %75 = sext i32 %list_len_inc1496.i to i64
  %list_value_ptr1521.i = getelementptr inbounds double, ptr %list_value_base1520.i, i64 %75
  %list_tag_base1523.i = load ptr, ptr %list_tag_base_slot1466.i, align 8
  %list_tag_ptr1524.i = getelementptr inbounds i32, ptr %list_tag_base1523.i, i64 %75
  store double 1.000000e+00, ptr %list_value_ptr1521.i, align 8
  store i32 4, ptr %list_tag_ptr1524.i, align 4
  %list_len_inc1525.i = add i32 %list_len1470.i, 2
  store i32 %list_len_inc1525.i, ptr %list_length_ptr1461.i, align 4
  %dict_id1548.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id1549.i = add i32 %dict_id1548.i, 1
  store i32 %next_dict_id1549.i, ptr @pyib_next_dict_id, align 4
  %76 = sext i32 %dict_id1548.i to i64
  %dict_length_ptr1550.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %76
  store i32 0, ptr %dict_length_ptr1550.i, align 4
  %dict_capacity_ptr1551.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_capacities, i64 0, i64 %76
  store i32 8, ptr %dict_capacity_ptr1551.i, align 4
  %dict_key_values_alloc1552.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc1553.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc1554.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc1555.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot1556.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %76
  store ptr %dict_key_values_alloc1552.i, ptr %dict_key_values_slot1556.i, align 8
  %dict_key_tags_slot1557.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %76
  store ptr %dict_key_tags_alloc1553.i, ptr %dict_key_tags_slot1557.i, align 8
  %dict_values_slot1558.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %76
  store ptr %dict_values_alloc1554.i, ptr %dict_values_slot1558.i, align 8
  %dict_value_tags_slot1559.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %76
  store ptr %dict_value_tags_alloc1555.i, ptr %dict_value_tags_slot1559.i, align 8
  %list_value_base1563.i = load ptr, ptr %list_value_base_slot1465.i, align 8
  %list_tag_base1566.i = load ptr, ptr %list_tag_base_slot1466.i, align 8
  %list_value1568.i = load double, ptr %list_value_base1563.i, align 8
  %list_tag1569.i = load i32, ptr %list_tag_base1566.i, align 4
  %dict_len1572.i = load i32, ptr %dict_length_ptr1550.i, align 4
  %dict_find_keep_going15792454.not.i = icmp eq i32 %dict_len1572.i, 0
  br i1 %dict_find_keep_going15792454.not.i, label %dict_find_after1577.i, label %dict_find_body1576.i.preheader

dict_find_body1576.i.preheader:                   ; preds = %list_grow_after1505.i
  %xtraiter37 = and i32 %dict_len1572.i, 1
  %77 = icmp eq i32 %dict_len1572.i, 1
  br i1 %77, label %dict_find_after1577.i.loopexit.unr-lcssa, label %dict_find_body1576.i.preheader.new

dict_find_body1576.i.preheader.new:               ; preds = %dict_find_body1576.i.preheader
  %unroll_iter40 = and i32 %dict_len1572.i, -2
  br label %dict_find_body1576.i

dict_find_body1576.i:                             ; preds = %dict_find_body1576.i, %dict_find_body1576.i.preheader.new
  %dict_find_next159724522456.i = phi i32 [ 0, %dict_find_body1576.i.preheader.new ], [ %dict_find_next1597.i.1, %dict_find_body1576.i ]
  %dict_find_next_result159524532455.i = phi i32 [ -1, %dict_find_body1576.i.preheader.new ], [ %dict_find_next_result1595.i.1, %dict_find_body1576.i ]
  %niter41 = phi i32 [ 0, %dict_find_body1576.i.preheader.new ], [ %niter41.next.1, %dict_find_body1576.i ]
  %dict_find_not_found_yet1582.i = icmp eq i32 %dict_find_next_result159524532455.i, -1
  %78 = sext i32 %dict_find_next159724522456.i to i64
  %dict_key_value_ptr1585.i = getelementptr inbounds double, ptr %dict_key_values_alloc1552.i, i64 %78
  %dict_key_value1586.i = load double, ptr %dict_key_value_ptr1585.i, align 8
  %dict_key_tag_ptr1589.i = getelementptr inbounds i32, ptr %dict_key_tags_alloc1553.i, i64 %78
  %dict_key_tag1590.i = load i32, ptr %dict_key_tag_ptr1589.i, align 4
  %value_tag_eq1591.i = icmp eq i32 %dict_key_tag1590.i, %list_tag1569.i
  %value_eq1592.i = fcmp oeq double %dict_key_value1586.i, %list_value1568.i
  %runtime_eq1593.i = and i1 %value_eq1592.i, %value_tag_eq1591.i
  %dict_find_should_store1594.i = and i1 %dict_find_not_found_yet1582.i, %runtime_eq1593.i
  %dict_find_next_result1595.i = select i1 %dict_find_should_store1594.i, i32 %dict_find_next159724522456.i, i32 %dict_find_next_result159524532455.i
  %dict_find_next1597.i = or disjoint i32 %dict_find_next159724522456.i, 1
  %dict_find_not_found_yet1582.i.1 = icmp eq i32 %dict_find_next_result1595.i, -1
  %79 = sext i32 %dict_find_next1597.i to i64
  %dict_key_value_ptr1585.i.1 = getelementptr inbounds double, ptr %dict_key_values_alloc1552.i, i64 %79
  %dict_key_value1586.i.1 = load double, ptr %dict_key_value_ptr1585.i.1, align 8
  %dict_key_tag_ptr1589.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_alloc1553.i, i64 %79
  %dict_key_tag1590.i.1 = load i32, ptr %dict_key_tag_ptr1589.i.1, align 4
  %value_tag_eq1591.i.1 = icmp eq i32 %dict_key_tag1590.i.1, %list_tag1569.i
  %value_eq1592.i.1 = fcmp oeq double %dict_key_value1586.i.1, %list_value1568.i
  %runtime_eq1593.i.1 = and i1 %value_eq1592.i.1, %value_tag_eq1591.i.1
  %dict_find_should_store1594.i.1 = and i1 %dict_find_not_found_yet1582.i.1, %runtime_eq1593.i.1
  %dict_find_next_result1595.i.1 = select i1 %dict_find_should_store1594.i.1, i32 %dict_find_next1597.i, i32 %dict_find_next_result1595.i
  %dict_find_next1597.i.1 = add nuw i32 %dict_find_next159724522456.i, 2
  %niter41.next.1 = add i32 %niter41, 2
  %niter41.ncmp.1.not = icmp eq i32 %niter41.next.1, %unroll_iter40
  br i1 %niter41.ncmp.1.not, label %dict_find_after1577.i.loopexit.unr-lcssa, label %dict_find_body1576.i

dict_find_after1577.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1576.i, %dict_find_body1576.i.preheader
  %dict_find_next_result1595.i.lcssa.ph = phi i32 [ undef, %dict_find_body1576.i.preheader ], [ %dict_find_next_result1595.i.1, %dict_find_body1576.i ]
  %dict_find_next159724522456.i.unr = phi i32 [ 0, %dict_find_body1576.i.preheader ], [ %dict_find_next1597.i.1, %dict_find_body1576.i ]
  %dict_find_next_result159524532455.i.unr = phi i32 [ -1, %dict_find_body1576.i.preheader ], [ %dict_find_next_result1595.i.1, %dict_find_body1576.i ]
  %lcmp.mod38.not = icmp eq i32 %xtraiter37, 0
  br i1 %lcmp.mod38.not, label %dict_find_after1577.i, label %dict_find_body1576.i.epil

dict_find_body1576.i.epil:                        ; preds = %dict_find_after1577.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1582.i.epil = icmp eq i32 %dict_find_next_result159524532455.i.unr, -1
  %80 = sext i32 %dict_find_next159724522456.i.unr to i64
  %dict_key_value_ptr1585.i.epil = getelementptr inbounds double, ptr %dict_key_values_alloc1552.i, i64 %80
  %dict_key_value1586.i.epil = load double, ptr %dict_key_value_ptr1585.i.epil, align 8
  %dict_key_tag_ptr1589.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_alloc1553.i, i64 %80
  %dict_key_tag1590.i.epil = load i32, ptr %dict_key_tag_ptr1589.i.epil, align 4
  %value_tag_eq1591.i.epil = icmp eq i32 %dict_key_tag1590.i.epil, %list_tag1569.i
  %value_eq1592.i.epil = fcmp oeq double %dict_key_value1586.i.epil, %list_value1568.i
  %runtime_eq1593.i.epil = and i1 %value_eq1592.i.epil, %value_tag_eq1591.i.epil
  %dict_find_should_store1594.i.epil = and i1 %dict_find_not_found_yet1582.i.epil, %runtime_eq1593.i.epil
  %dict_find_next_result1595.i.epil = select i1 %dict_find_should_store1594.i.epil, i32 %dict_find_next159724522456.i.unr, i32 %dict_find_next_result159524532455.i.unr
  br label %dict_find_after1577.i

dict_find_after1577.i:                            ; preds = %dict_find_body1576.i.epil, %dict_find_after1577.i.loopexit.unr-lcssa, %list_grow_after1505.i
  %dict_find_next_result15952453.lcssa.i = phi i32 [ -1, %list_grow_after1505.i ], [ %dict_find_next_result1595.i.lcssa.ph, %dict_find_after1577.i.loopexit.unr-lcssa ], [ %dict_find_next_result1595.i.epil, %dict_find_body1576.i.epil ]
  %dict_not_found1599.i = icmp eq i32 %dict_find_next_result15952453.lcssa.i, -1
  %dict_capacity1601.i = load i32, ptr %dict_capacity_ptr1551.i, align 4
  %dict_needs_growth1602.not.i = icmp ult i32 %dict_len1572.i, %dict_capacity1601.i
  br i1 %dict_needs_growth1602.not.i, label %dict_grow_after1604.i, label %dict_grow1603.i

dict_grow1603.i:                                  ; preds = %dict_find_after1577.i
  %dict_capacity_doubled1605.i = shl i32 %dict_capacity1601.i, 1
  %dict_value_bytes1606.i = shl i32 %dict_capacity1601.i, 4
  %dict_tag_bytes1607.i = shl i32 %dict_capacity1601.i, 3
  %dict_key_values1613.i = tail call ptr @realloc(ptr %dict_key_values_alloc1552.i, i32 %dict_value_bytes1606.i)
  store ptr %dict_key_values1613.i, ptr %dict_key_values_slot1556.i, align 8
  %dict_key_tags1614.i = load ptr, ptr %dict_key_tags_slot1557.i, align 8
  %dict_key_tags1615.i = tail call ptr @realloc(ptr %dict_key_tags1614.i, i32 %dict_tag_bytes1607.i)
  store ptr %dict_key_tags1615.i, ptr %dict_key_tags_slot1557.i, align 8
  %dict_values1616.i = load ptr, ptr %dict_values_slot1558.i, align 8
  %dict_values1617.i = tail call ptr @realloc(ptr %dict_values1616.i, i32 %dict_value_bytes1606.i)
  store ptr %dict_values1617.i, ptr %dict_values_slot1558.i, align 8
  %dict_value_tags1618.i = load ptr, ptr %dict_value_tags_slot1559.i, align 8
  %dict_value_tags1619.i = tail call ptr @realloc(ptr %dict_value_tags1618.i, i32 %dict_tag_bytes1607.i)
  store ptr %dict_value_tags1619.i, ptr %dict_value_tags_slot1559.i, align 8
  store i32 %dict_capacity_doubled1605.i, ptr %dict_capacity_ptr1551.i, align 4
  br label %dict_grow_after1604.i

dict_grow_after1604.i:                            ; preds = %dict_grow1603.i, %dict_find_after1577.i
  %dict_store_index1620.i = select i1 %dict_not_found1599.i, i32 %dict_len1572.i, i32 %dict_find_next_result15952453.lcssa.i
  %dict_key_values_base1622.i = load ptr, ptr %dict_key_values_slot1556.i, align 8
  %81 = sext i32 %dict_store_index1620.i to i64
  %dict_key_value_ptr1623.i = getelementptr inbounds double, ptr %dict_key_values_base1622.i, i64 %81
  store double %list_value1568.i, ptr %dict_key_value_ptr1623.i, align 8
  %dict_key_tags_base1625.i = load ptr, ptr %dict_key_tags_slot1557.i, align 8
  %dict_key_tag_ptr1626.i = getelementptr inbounds i32, ptr %dict_key_tags_base1625.i, i64 %81
  store i32 %list_tag1569.i, ptr %dict_key_tag_ptr1626.i, align 4
  %dict_values_base1628.i = load ptr, ptr %dict_values_slot1558.i, align 8
  %dict_value_ptr1629.i = getelementptr inbounds double, ptr %dict_values_base1628.i, i64 %81
  store double 4.000000e+00, ptr %dict_value_ptr1629.i, align 8
  %dict_value_tags_base1631.i = load ptr, ptr %dict_value_tags_slot1559.i, align 8
  %dict_value_tag_ptr1632.i = getelementptr inbounds i32, ptr %dict_value_tags_base1631.i, i64 %81
  store i32 0, ptr %dict_value_tag_ptr1632.i, align 4
  %dict_len_inc1633.i = zext i1 %dict_not_found1599.i to i32
  %dict_next_len1634.i = add i32 %dict_len1572.i, %dict_len_inc1633.i
  store i32 %dict_next_len1634.i, ptr %dict_length_ptr1550.i, align 4
  %list_value_base1637.i = load ptr, ptr %list_value_base_slot1465.i, align 8
  %list_value_ptr1638.i = getelementptr inbounds double, ptr %list_value_base1637.i, i64 1
  %list_tag_base1640.i = load ptr, ptr %list_tag_base_slot1466.i, align 8
  %list_tag_ptr1641.i = getelementptr inbounds i32, ptr %list_tag_base1640.i, i64 1
  %list_value1642.i = load double, ptr %list_value_ptr1638.i, align 8
  %list_tag1643.i = load i32, ptr %list_tag_ptr1641.i, align 4
  %dict_find_keep_going16532461.not.i = icmp eq i32 %dict_next_len1634.i, 0
  br i1 %dict_find_keep_going16532461.not.i, label %dict_find_after1651.i, label %dict_find_body1650.i.preheader

dict_find_body1650.i.preheader:                   ; preds = %dict_grow_after1604.i
  %82 = add i32 %dict_len1572.i, %dict_len_inc1633.i
  %xtraiter42 = and i32 %dict_next_len1634.i, 1
  %83 = icmp eq i32 %82, 1
  br i1 %83, label %dict_find_after1651.i.loopexit.unr-lcssa, label %dict_find_body1650.i.preheader.new

dict_find_body1650.i.preheader.new:               ; preds = %dict_find_body1650.i.preheader
  %unroll_iter45 = and i32 %dict_next_len1634.i, -2
  br label %dict_find_body1650.i

dict_find_body1650.i:                             ; preds = %dict_find_body1650.i, %dict_find_body1650.i.preheader.new
  %dict_find_next167124592463.i = phi i32 [ 0, %dict_find_body1650.i.preheader.new ], [ %dict_find_next1671.i.1, %dict_find_body1650.i ]
  %dict_find_next_result166924602462.i = phi i32 [ -1, %dict_find_body1650.i.preheader.new ], [ %dict_find_next_result1669.i.1, %dict_find_body1650.i ]
  %niter46 = phi i32 [ 0, %dict_find_body1650.i.preheader.new ], [ %niter46.next.1, %dict_find_body1650.i ]
  %dict_find_not_found_yet1656.i = icmp eq i32 %dict_find_next_result166924602462.i, -1
  %84 = sext i32 %dict_find_next167124592463.i to i64
  %dict_key_value_ptr1659.i = getelementptr inbounds double, ptr %dict_key_values_base1622.i, i64 %84
  %dict_key_value1660.i = load double, ptr %dict_key_value_ptr1659.i, align 8
  %dict_key_tag_ptr1663.i = getelementptr inbounds i32, ptr %dict_key_tags_base1625.i, i64 %84
  %dict_key_tag1664.i = load i32, ptr %dict_key_tag_ptr1663.i, align 4
  %value_tag_eq1665.i = icmp eq i32 %dict_key_tag1664.i, %list_tag1643.i
  %value_eq1666.i = fcmp oeq double %dict_key_value1660.i, %list_value1642.i
  %runtime_eq1667.i = and i1 %value_eq1666.i, %value_tag_eq1665.i
  %dict_find_should_store1668.i = and i1 %dict_find_not_found_yet1656.i, %runtime_eq1667.i
  %dict_find_next_result1669.i = select i1 %dict_find_should_store1668.i, i32 %dict_find_next167124592463.i, i32 %dict_find_next_result166924602462.i
  %dict_find_next1671.i = or disjoint i32 %dict_find_next167124592463.i, 1
  %dict_find_not_found_yet1656.i.1 = icmp eq i32 %dict_find_next_result1669.i, -1
  %85 = sext i32 %dict_find_next1671.i to i64
  %dict_key_value_ptr1659.i.1 = getelementptr inbounds double, ptr %dict_key_values_base1622.i, i64 %85
  %dict_key_value1660.i.1 = load double, ptr %dict_key_value_ptr1659.i.1, align 8
  %dict_key_tag_ptr1663.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1625.i, i64 %85
  %dict_key_tag1664.i.1 = load i32, ptr %dict_key_tag_ptr1663.i.1, align 4
  %value_tag_eq1665.i.1 = icmp eq i32 %dict_key_tag1664.i.1, %list_tag1643.i
  %value_eq1666.i.1 = fcmp oeq double %dict_key_value1660.i.1, %list_value1642.i
  %runtime_eq1667.i.1 = and i1 %value_eq1666.i.1, %value_tag_eq1665.i.1
  %dict_find_should_store1668.i.1 = and i1 %dict_find_not_found_yet1656.i.1, %runtime_eq1667.i.1
  %dict_find_next_result1669.i.1 = select i1 %dict_find_should_store1668.i.1, i32 %dict_find_next1671.i, i32 %dict_find_next_result1669.i
  %dict_find_next1671.i.1 = add nuw i32 %dict_find_next167124592463.i, 2
  %niter46.next.1 = add i32 %niter46, 2
  %niter46.ncmp.1.not = icmp eq i32 %niter46.next.1, %unroll_iter45
  br i1 %niter46.ncmp.1.not, label %dict_find_after1651.i.loopexit.unr-lcssa, label %dict_find_body1650.i

dict_find_after1651.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1650.i, %dict_find_body1650.i.preheader
  %dict_find_next_result1669.i.lcssa.ph = phi i32 [ undef, %dict_find_body1650.i.preheader ], [ %dict_find_next_result1669.i.1, %dict_find_body1650.i ]
  %dict_find_next167124592463.i.unr = phi i32 [ 0, %dict_find_body1650.i.preheader ], [ %dict_find_next1671.i.1, %dict_find_body1650.i ]
  %dict_find_next_result166924602462.i.unr = phi i32 [ -1, %dict_find_body1650.i.preheader ], [ %dict_find_next_result1669.i.1, %dict_find_body1650.i ]
  %lcmp.mod43.not = icmp eq i32 %xtraiter42, 0
  br i1 %lcmp.mod43.not, label %dict_find_after1651.i, label %dict_find_body1650.i.epil

dict_find_body1650.i.epil:                        ; preds = %dict_find_after1651.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1656.i.epil = icmp eq i32 %dict_find_next_result166924602462.i.unr, -1
  %86 = sext i32 %dict_find_next167124592463.i.unr to i64
  %dict_key_value_ptr1659.i.epil = getelementptr inbounds double, ptr %dict_key_values_base1622.i, i64 %86
  %dict_key_value1660.i.epil = load double, ptr %dict_key_value_ptr1659.i.epil, align 8
  %dict_key_tag_ptr1663.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1625.i, i64 %86
  %dict_key_tag1664.i.epil = load i32, ptr %dict_key_tag_ptr1663.i.epil, align 4
  %value_tag_eq1665.i.epil = icmp eq i32 %dict_key_tag1664.i.epil, %list_tag1643.i
  %value_eq1666.i.epil = fcmp oeq double %dict_key_value1660.i.epil, %list_value1642.i
  %runtime_eq1667.i.epil = and i1 %value_eq1666.i.epil, %value_tag_eq1665.i.epil
  %dict_find_should_store1668.i.epil = and i1 %dict_find_not_found_yet1656.i.epil, %runtime_eq1667.i.epil
  %dict_find_next_result1669.i.epil = select i1 %dict_find_should_store1668.i.epil, i32 %dict_find_next167124592463.i.unr, i32 %dict_find_next_result166924602462.i.unr
  br label %dict_find_after1651.i

dict_find_after1651.i:                            ; preds = %dict_find_body1650.i.epil, %dict_find_after1651.i.loopexit.unr-lcssa, %dict_grow_after1604.i
  %dict_find_next_result16692460.lcssa.i = phi i32 [ -1, %dict_grow_after1604.i ], [ %dict_find_next_result1669.i.lcssa.ph, %dict_find_after1651.i.loopexit.unr-lcssa ], [ %dict_find_next_result1669.i.epil, %dict_find_body1650.i.epil ]
  %dict_not_found1673.i = icmp eq i32 %dict_find_next_result16692460.lcssa.i, -1
  %dict_capacity1675.i = load i32, ptr %dict_capacity_ptr1551.i, align 4
  %dict_needs_growth1676.not.i = icmp ult i32 %dict_next_len1634.i, %dict_capacity1675.i
  br i1 %dict_needs_growth1676.not.i, label %dict_grow_after1678.i, label %dict_grow1677.i

dict_grow1677.i:                                  ; preds = %dict_find_after1651.i
  %dict_capacity_doubled1679.i = shl i32 %dict_capacity1675.i, 1
  %dict_value_bytes1680.i = shl i32 %dict_capacity1675.i, 4
  %dict_tag_bytes1681.i = shl i32 %dict_capacity1675.i, 3
  %dict_key_values1687.i = tail call ptr @realloc(ptr %dict_key_values_base1622.i, i32 %dict_value_bytes1680.i)
  store ptr %dict_key_values1687.i, ptr %dict_key_values_slot1556.i, align 8
  %dict_key_tags1688.i = load ptr, ptr %dict_key_tags_slot1557.i, align 8
  %dict_key_tags1689.i = tail call ptr @realloc(ptr %dict_key_tags1688.i, i32 %dict_tag_bytes1681.i)
  store ptr %dict_key_tags1689.i, ptr %dict_key_tags_slot1557.i, align 8
  %dict_values1690.i = load ptr, ptr %dict_values_slot1558.i, align 8
  %dict_values1691.i = tail call ptr @realloc(ptr %dict_values1690.i, i32 %dict_value_bytes1680.i)
  store ptr %dict_values1691.i, ptr %dict_values_slot1558.i, align 8
  %dict_value_tags1692.i = load ptr, ptr %dict_value_tags_slot1559.i, align 8
  %dict_value_tags1693.i = tail call ptr @realloc(ptr %dict_value_tags1692.i, i32 %dict_tag_bytes1681.i)
  store ptr %dict_value_tags1693.i, ptr %dict_value_tags_slot1559.i, align 8
  store i32 %dict_capacity_doubled1679.i, ptr %dict_capacity_ptr1551.i, align 4
  br label %dict_grow_after1678.i

dict_grow_after1678.i:                            ; preds = %dict_grow1677.i, %dict_find_after1651.i
  %dict_store_index1694.i = select i1 %dict_not_found1673.i, i32 %dict_next_len1634.i, i32 %dict_find_next_result16692460.lcssa.i
  %dict_key_values_base1696.i = load ptr, ptr %dict_key_values_slot1556.i, align 8
  %87 = sext i32 %dict_store_index1694.i to i64
  %dict_key_value_ptr1697.i = getelementptr inbounds double, ptr %dict_key_values_base1696.i, i64 %87
  store double %list_value1642.i, ptr %dict_key_value_ptr1697.i, align 8
  %dict_key_tags_base1699.i = load ptr, ptr %dict_key_tags_slot1557.i, align 8
  %dict_key_tag_ptr1700.i = getelementptr inbounds i32, ptr %dict_key_tags_base1699.i, i64 %87
  store i32 %list_tag1643.i, ptr %dict_key_tag_ptr1700.i, align 4
  %dict_values_base1702.i = load ptr, ptr %dict_values_slot1558.i, align 8
  %dict_value_ptr1703.i = getelementptr inbounds double, ptr %dict_values_base1702.i, i64 %87
  store double 5.000000e+00, ptr %dict_value_ptr1703.i, align 8
  %dict_value_tags_base1705.i = load ptr, ptr %dict_value_tags_slot1559.i, align 8
  %dict_value_tag_ptr1706.i = getelementptr inbounds i32, ptr %dict_value_tags_base1705.i, i64 %87
  store i32 0, ptr %dict_value_tag_ptr1706.i, align 4
  %dict_len_inc1707.i = zext i1 %dict_not_found1673.i to i32
  %dict_next_len1708.i = add i32 %dict_next_len1634.i, %dict_len_inc1707.i
  store i32 %dict_next_len1708.i, ptr %dict_length_ptr1550.i, align 4
  %dict_find_keep_going17512468.not.i = icmp eq i32 %dict_next_len1708.i, 0
  br i1 %dict_find_keep_going17512468.not.i, label %dict_find_after1749.i, label %dict_find_body1748.i.preheader

dict_find_body1748.i.preheader:                   ; preds = %dict_grow_after1678.i
  %88 = add i32 %dict_len1572.i, %dict_len_inc1633.i
  %89 = add i32 %88, %dict_len_inc1707.i
  %xtraiter47 = and i32 %dict_next_len1708.i, 1
  %90 = icmp eq i32 %89, 1
  br i1 %90, label %dict_find_after1749.i.loopexit.unr-lcssa, label %dict_find_body1748.i.preheader.new

dict_find_body1748.i.preheader.new:               ; preds = %dict_find_body1748.i.preheader
  %unroll_iter50 = and i32 %dict_next_len1708.i, -2
  br label %dict_find_body1748.i

dict_find_body1748.i:                             ; preds = %dict_find_body1748.i, %dict_find_body1748.i.preheader.new
  %dict_find_next176924662470.i = phi i32 [ 0, %dict_find_body1748.i.preheader.new ], [ %dict_find_next1769.i.1, %dict_find_body1748.i ]
  %dict_find_next_result176724672469.i = phi i32 [ -1, %dict_find_body1748.i.preheader.new ], [ %dict_find_next_result1767.i.1, %dict_find_body1748.i ]
  %niter51 = phi i32 [ 0, %dict_find_body1748.i.preheader.new ], [ %niter51.next.1, %dict_find_body1748.i ]
  %dict_find_not_found_yet1754.i = icmp eq i32 %dict_find_next_result176724672469.i, -1
  %91 = sext i32 %dict_find_next176924662470.i to i64
  %dict_key_value_ptr1757.i = getelementptr inbounds double, ptr %dict_key_values_base1696.i, i64 %91
  %dict_key_value1758.i = load double, ptr %dict_key_value_ptr1757.i, align 8
  %dict_key_tag_ptr1761.i = getelementptr inbounds i32, ptr %dict_key_tags_base1699.i, i64 %91
  %dict_key_tag1762.i = load i32, ptr %dict_key_tag_ptr1761.i, align 4
  %value_tag_eq1763.i = icmp eq i32 %dict_key_tag1762.i, 4
  %value_eq1764.i = fcmp oeq double %dict_key_value1758.i, 0.000000e+00
  %runtime_eq1765.i = and i1 %value_eq1764.i, %value_tag_eq1763.i
  %dict_find_should_store1766.i = and i1 %dict_find_not_found_yet1754.i, %runtime_eq1765.i
  %dict_find_next_result1767.i = select i1 %dict_find_should_store1766.i, i32 %dict_find_next176924662470.i, i32 %dict_find_next_result176724672469.i
  %dict_find_next1769.i = or disjoint i32 %dict_find_next176924662470.i, 1
  %dict_find_not_found_yet1754.i.1 = icmp eq i32 %dict_find_next_result1767.i, -1
  %92 = sext i32 %dict_find_next1769.i to i64
  %dict_key_value_ptr1757.i.1 = getelementptr inbounds double, ptr %dict_key_values_base1696.i, i64 %92
  %dict_key_value1758.i.1 = load double, ptr %dict_key_value_ptr1757.i.1, align 8
  %dict_key_tag_ptr1761.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1699.i, i64 %92
  %dict_key_tag1762.i.1 = load i32, ptr %dict_key_tag_ptr1761.i.1, align 4
  %value_tag_eq1763.i.1 = icmp eq i32 %dict_key_tag1762.i.1, 4
  %value_eq1764.i.1 = fcmp oeq double %dict_key_value1758.i.1, 0.000000e+00
  %runtime_eq1765.i.1 = and i1 %value_eq1764.i.1, %value_tag_eq1763.i.1
  %dict_find_should_store1766.i.1 = and i1 %dict_find_not_found_yet1754.i.1, %runtime_eq1765.i.1
  %dict_find_next_result1767.i.1 = select i1 %dict_find_should_store1766.i.1, i32 %dict_find_next1769.i, i32 %dict_find_next_result1767.i
  %dict_find_next1769.i.1 = add nuw i32 %dict_find_next176924662470.i, 2
  %niter51.next.1 = add i32 %niter51, 2
  %niter51.ncmp.1.not = icmp eq i32 %niter51.next.1, %unroll_iter50
  br i1 %niter51.ncmp.1.not, label %dict_find_after1749.i.loopexit.unr-lcssa, label %dict_find_body1748.i

dict_find_after1749.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1748.i, %dict_find_body1748.i.preheader
  %dict_find_next_result1767.i.lcssa.ph = phi i32 [ undef, %dict_find_body1748.i.preheader ], [ %dict_find_next_result1767.i.1, %dict_find_body1748.i ]
  %dict_find_next176924662470.i.unr = phi i32 [ 0, %dict_find_body1748.i.preheader ], [ %dict_find_next1769.i.1, %dict_find_body1748.i ]
  %dict_find_next_result176724672469.i.unr = phi i32 [ -1, %dict_find_body1748.i.preheader ], [ %dict_find_next_result1767.i.1, %dict_find_body1748.i ]
  %lcmp.mod48.not = icmp eq i32 %xtraiter47, 0
  br i1 %lcmp.mod48.not, label %dict_find_after1749.i, label %dict_find_body1748.i.epil

dict_find_body1748.i.epil:                        ; preds = %dict_find_after1749.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1754.i.epil = icmp eq i32 %dict_find_next_result176724672469.i.unr, -1
  %93 = sext i32 %dict_find_next176924662470.i.unr to i64
  %dict_key_value_ptr1757.i.epil = getelementptr inbounds double, ptr %dict_key_values_base1696.i, i64 %93
  %dict_key_value1758.i.epil = load double, ptr %dict_key_value_ptr1757.i.epil, align 8
  %dict_key_tag_ptr1761.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1699.i, i64 %93
  %dict_key_tag1762.i.epil = load i32, ptr %dict_key_tag_ptr1761.i.epil, align 4
  %value_tag_eq1763.i.epil = icmp eq i32 %dict_key_tag1762.i.epil, 4
  %value_eq1764.i.epil = fcmp oeq double %dict_key_value1758.i.epil, 0.000000e+00
  %runtime_eq1765.i.epil = and i1 %value_eq1764.i.epil, %value_tag_eq1763.i.epil
  %dict_find_should_store1766.i.epil = and i1 %dict_find_not_found_yet1754.i.epil, %runtime_eq1765.i.epil
  %dict_find_next_result1767.i.epil = select i1 %dict_find_should_store1766.i.epil, i32 %dict_find_next176924662470.i.unr, i32 %dict_find_next_result176724672469.i.unr
  br label %dict_find_after1749.i

dict_find_after1749.i:                            ; preds = %dict_find_body1748.i.epil, %dict_find_after1749.i.loopexit.unr-lcssa, %dict_grow_after1678.i
  %dict_find_next_result17672467.lcssa.i = phi i32 [ -1, %dict_grow_after1678.i ], [ %dict_find_next_result1767.i.lcssa.ph, %dict_find_after1749.i.loopexit.unr-lcssa ], [ %dict_find_next_result1767.i.epil, %dict_find_body1748.i.epil ]
  %94 = sext i32 %dict_find_next_result17672467.lcssa.i to i64
  %dict_value_ptr1773.i = getelementptr inbounds double, ptr %dict_values_base1702.i, i64 %94
  %dict_value_tag_ptr1776.i = getelementptr inbounds i32, ptr %dict_value_tags_base1705.i, i64 %94
  %dict_value1777.i = load double, ptr %dict_value_ptr1773.i, align 8
  %dict_value_tag1778.i = load i32, ptr %dict_value_tag_ptr1776.i, align 4
  switch i32 %dict_value_tag1778.i, label %print_number1794.i [
    i32 1, label %print_bool1789.i
    i32 5, label %print_list1791.i
    i32 7, label %print_tuple1792.i
    i32 6, label %print_dict1793.i
    i32 4, label %print_string1790.i
  ]

print_bool1789.i:                                 ; preds = %dict_find_after1749.i
  %bool_true1805.i = fcmp ueq double %dict_value1777.i, 0.000000e+00
  br i1 %bool_true1805.i, label %print_false1807.i, label %print_true1806.i

print_string1790.i:                               ; preds = %dict_find_after1749.i
  %string_id1810.i = fptoui double %dict_value1777.i to i32
  switch i32 %string_id1810.i, label %print_after1795.i [
    i32 0, label %print_string_01812.i
    i32 1, label %print_string_11813.i
  ]

print_list1791.i:                                 ; preds = %dict_find_after1749.i
  %putchar2350.i = tail call i32 @putchar(i32 91)
  %list_len_id1817.i = fptoui double %dict_value1777.i to i32
  %95 = sext i32 %list_len_id1817.i to i64
  %list_length_ptr1818.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %95
  %list_len1819.i = load i32, ptr %list_length_ptr1818.i, align 4
  %print_list_keep_going18252477.not.i = icmp eq i32 %list_len1819.i, 0
  br i1 %print_list_keep_going18252477.not.i, label %print_list_after1823.i, label %print_list_body1822.lr.ph.i

print_list_body1822.lr.ph.i:                      ; preds = %print_list1791.i
  %list_value_base_slot1832.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %95
  %list_value_base1833.peel.i = load ptr, ptr %list_value_base_slot1832.i, align 8
  %list_value1838.peel.i = load double, ptr %list_value_base1833.peel.i, align 8
  %print_inline_number_call1840.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1838.peel.i)
  %print_list_keep_going1825.peel.not.i = icmp eq i32 %list_len1819.i, 1
  br i1 %print_list_keep_going1825.peel.not.i, label %print_list_after1823.i, label %print_list_body1822.i

print_tuple1792.i:                                ; preds = %dict_find_after1749.i
  %putchar2346.i = tail call i32 @putchar(i32 40)
  %list_len_id1845.i = fptoui double %dict_value1777.i to i32
  %96 = sext i32 %list_len_id1845.i to i64
  %list_length_ptr1846.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %96
  %list_len1847.i = load i32, ptr %list_length_ptr1846.i, align 4
  %cond2518.i = icmp eq i32 %list_len1847.i, 0
  br i1 %cond2518.i, label %print_tuple_close1872.i, label %print_list_body1850.lr.ph.i

print_list_body1850.lr.ph.i:                      ; preds = %print_tuple1792.i
  %list_value_base_slot1860.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %96
  %list_value_base1861.peel.i = load ptr, ptr %list_value_base_slot1860.i, align 8
  %list_value1866.peel.i = load double, ptr %list_value_base1861.peel.i, align 8
  %print_inline_number_call1868.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1866.peel.i)
  %cond2519.i = icmp eq i32 %list_len1847.i, 1
  br i1 %cond2519.i, label %print_tuple_single_comma1871.i, label %print_list_body1850.i

print_dict1793.i:                                 ; preds = %dict_find_after1749.i
  %putchar2343.i = tail call i32 @putchar(i32 123)
  %dict_len_id1877.i = fptoui double %dict_value1777.i to i32
  %97 = sext i32 %dict_len_id1877.i to i64
  %dict_length_ptr1878.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %97
  %dict_len1879.i = load i32, ptr %dict_length_ptr1878.i, align 4
  %print_dict_keep_going18862473.not.i = icmp eq i32 %dict_len1879.i, 0
  br i1 %print_dict_keep_going18862473.not.i, label %print_dict_after1884.i, label %print_dict_body1883.lr.ph.i

print_dict_body1883.lr.ph.i:                      ; preds = %print_dict1793.i
  %dict_key_values_slot1892.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %97
  %dict_values_slot1900.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %97
  %dict_key_values_base1893.peel.i = load ptr, ptr %dict_key_values_slot1892.i, align 8
  %print_dict_key1895.peel.i = load double, ptr %dict_key_values_base1893.peel.i, align 8
  %dict_values_base1901.peel.i = load ptr, ptr %dict_values_slot1900.i, align 8
  %print_dict_value1903.peel.i = load double, ptr %dict_values_base1901.peel.i, align 8
  %print_inline_number_call1908.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1895.peel.i)
  %print_dict_colon1909.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1910.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1903.peel.i)
  %print_dict_keep_going1886.peel.not.i = icmp eq i32 %dict_len1879.i, 1
  br i1 %print_dict_keep_going1886.peel.not.i, label %print_dict_after1884.i, label %print_dict_body1883.i

print_number1794.i:                               ; preds = %dict_find_after1749.i
  %print_number_call1914.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value1777.i)
  br label %print_after1795.i

print_after1795.i:                                ; preds = %print_dict_after1884.i, %print_tuple_close1872.i, %print_list_after1823.i, %print_string_11813.i, %print_string_01812.i, %print_false1807.i, %print_true1806.i, %print_number1794.i, %print_string1790.i
  %list_value_base1960.i = load ptr, ptr getelementptr inbounds ([16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 8), align 16
  %list_value_ptr1961.i = getelementptr inbounds double, ptr %list_value_base1960.i, i64 %76
  %list_tag_base1963.i = load ptr, ptr getelementptr inbounds ([16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 8), align 16
  %list_tag_ptr1964.i = getelementptr inbounds i32, ptr %list_tag_base1963.i, i64 %76
  store double 1.000000e+00, ptr %list_value_ptr1961.i, align 8
  store i32 4, ptr %list_tag_ptr1964.i, align 4
  %dict_len1990.i = load i32, ptr %dict_length_ptr1550.i, align 4
  %dict_find_keep_going19972481.not.i = icmp eq i32 %dict_len1990.i, 0
  br i1 %dict_find_keep_going19972481.not.i, label %dict_find_after1995.i, label %dict_find_body1994.lr.ph.i

dict_find_body1994.lr.ph.i:                       ; preds = %print_after1795.i
  %dict_key_values_base2002.i = load ptr, ptr %dict_key_values_slot1556.i, align 8
  %dict_key_tags_base2006.i = load ptr, ptr %dict_key_tags_slot1557.i, align 8
  %xtraiter52 = and i32 %dict_len1990.i, 1
  %98 = icmp eq i32 %dict_len1990.i, 1
  br i1 %98, label %dict_find_after1995.i.loopexit.unr-lcssa, label %dict_find_body1994.lr.ph.i.new

dict_find_body1994.lr.ph.i.new:                   ; preds = %dict_find_body1994.lr.ph.i
  %unroll_iter55 = and i32 %dict_len1990.i, -2
  br label %dict_find_body1994.i

print_true1806.i:                                 ; preds = %print_bool1789.i
  %puts2354.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %print_after1795.i

print_false1807.i:                                ; preds = %print_bool1789.i
  %puts2353.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %print_after1795.i

print_string_01812.i:                             ; preds = %print_string1790.i
  %puts2342.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %print_after1795.i

print_string_11813.i:                             ; preds = %print_string1790.i
  %puts2341.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %print_after1795.i

print_list_body1822.i:                            ; preds = %print_list_body1822.lr.ph.i, %print_list_body1822.i
  %storemerge23512478.i = phi i32 [ %print_list_next1842.i, %print_list_body1822.i ], [ 1, %print_list_body1822.lr.ph.i ]
  %print_list_comma_call1830.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base1833.i = load ptr, ptr %list_value_base_slot1832.i, align 8
  %99 = sext i32 %storemerge23512478.i to i64
  %list_value_ptr1834.i = getelementptr inbounds double, ptr %list_value_base1833.i, i64 %99
  %list_value1838.i = load double, ptr %list_value_ptr1834.i, align 8
  %print_inline_number_call1840.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1838.i)
  %print_list_next1842.i = add nuw i32 %storemerge23512478.i, 1
  %print_list_keep_going1825.i = icmp ult i32 %print_list_next1842.i, %list_len1819.i
  br i1 %print_list_keep_going1825.i, label %print_list_body1822.i, label %print_list_after1823.i, !llvm.loop !14

print_list_after1823.i:                           ; preds = %print_list_body1822.i, %print_list_body1822.lr.ph.i, %print_list1791.i
  %puts2352.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %print_after1795.i

print_list_body1850.i:                            ; preds = %print_list_body1850.lr.ph.i, %print_list_body1850.i
  %storemerge23472476.i = phi i32 [ %print_list_next1870.i, %print_list_body1850.i ], [ 1, %print_list_body1850.lr.ph.i ]
  %print_list_comma_call1858.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base1861.i = load ptr, ptr %list_value_base_slot1860.i, align 8
  %100 = sext i32 %storemerge23472476.i to i64
  %list_value_ptr1862.i = getelementptr inbounds double, ptr %list_value_base1861.i, i64 %100
  %list_value1866.i = load double, ptr %list_value_ptr1862.i, align 8
  %print_inline_number_call1868.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value1866.i)
  %print_list_next1870.i = add nuw i32 %storemerge23472476.i, 1
  %print_list_keep_going1853.i = icmp ult i32 %print_list_next1870.i, %list_len1847.i
  br i1 %print_list_keep_going1853.i, label %print_list_body1850.i, label %print_tuple_close1872.i, !llvm.loop !15

print_tuple_single_comma1871.i:                   ; preds = %print_list_body1850.lr.ph.i
  %putchar2348.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1872.i

print_tuple_close1872.i:                          ; preds = %print_list_body1850.i, %print_tuple_single_comma1871.i, %print_tuple1792.i
  %puts2349.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %print_after1795.i

print_dict_body1883.i:                            ; preds = %print_dict_body1883.lr.ph.i, %print_dict_body1883.i
  %storemerge23442474.i = phi i32 [ %print_dict_next1912.i, %print_dict_body1883.i ], [ 1, %print_dict_body1883.lr.ph.i ]
  %print_dict_comma_call1891.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_base1893.i = load ptr, ptr %dict_key_values_slot1892.i, align 8
  %101 = sext i32 %storemerge23442474.i to i64
  %dict_key_value_ptr1894.i = getelementptr inbounds double, ptr %dict_key_values_base1893.i, i64 %101
  %print_dict_key1895.i = load double, ptr %dict_key_value_ptr1894.i, align 8
  %dict_values_base1901.i = load ptr, ptr %dict_values_slot1900.i, align 8
  %dict_value_ptr1902.i = getelementptr inbounds double, ptr %dict_values_base1901.i, i64 %101
  %print_dict_value1903.i = load double, ptr %dict_value_ptr1902.i, align 8
  %print_inline_number_call1908.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key1895.i)
  %print_dict_colon1909.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call1910.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value1903.i)
  %print_dict_next1912.i = add nuw i32 %storemerge23442474.i, 1
  %print_dict_keep_going1886.i = icmp ult i32 %print_dict_next1912.i, %dict_len1879.i
  br i1 %print_dict_keep_going1886.i, label %print_dict_body1883.i, label %print_dict_after1884.i, !llvm.loop !16

print_dict_after1884.i:                           ; preds = %print_dict_body1883.i, %print_dict_body1883.lr.ph.i, %print_dict1793.i
  %puts2345.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %print_after1795.i

dict_find_body1994.i:                             ; preds = %dict_find_body1994.i, %dict_find_body1994.lr.ph.i.new
  %dict_find_next201524792483.i = phi i32 [ 0, %dict_find_body1994.lr.ph.i.new ], [ %dict_find_next2015.i.1, %dict_find_body1994.i ]
  %dict_find_next_result201324802482.i = phi i32 [ -1, %dict_find_body1994.lr.ph.i.new ], [ %dict_find_next_result2013.i.1, %dict_find_body1994.i ]
  %niter56 = phi i32 [ 0, %dict_find_body1994.lr.ph.i.new ], [ %niter56.next.1, %dict_find_body1994.i ]
  %dict_find_not_found_yet2000.i = icmp eq i32 %dict_find_next_result201324802482.i, -1
  %102 = sext i32 %dict_find_next201524792483.i to i64
  %dict_key_value_ptr2003.i = getelementptr inbounds double, ptr %dict_key_values_base2002.i, i64 %102
  %dict_key_value2004.i = load double, ptr %dict_key_value_ptr2003.i, align 8
  %dict_key_tag_ptr2007.i = getelementptr inbounds i32, ptr %dict_key_tags_base2006.i, i64 %102
  %dict_key_tag2008.i = load i32, ptr %dict_key_tag_ptr2007.i, align 4
  %value_tag_eq2009.i = icmp eq i32 %dict_key_tag2008.i, 4
  %value_eq2010.i = fcmp oeq double %dict_key_value2004.i, 1.000000e+00
  %runtime_eq2011.i = and i1 %value_eq2010.i, %value_tag_eq2009.i
  %dict_find_should_store2012.i = and i1 %dict_find_not_found_yet2000.i, %runtime_eq2011.i
  %dict_find_next_result2013.i = select i1 %dict_find_should_store2012.i, i32 %dict_find_next201524792483.i, i32 %dict_find_next_result201324802482.i
  %dict_find_next2015.i = or disjoint i32 %dict_find_next201524792483.i, 1
  %dict_find_not_found_yet2000.i.1 = icmp eq i32 %dict_find_next_result2013.i, -1
  %103 = sext i32 %dict_find_next2015.i to i64
  %dict_key_value_ptr2003.i.1 = getelementptr inbounds double, ptr %dict_key_values_base2002.i, i64 %103
  %dict_key_value2004.i.1 = load double, ptr %dict_key_value_ptr2003.i.1, align 8
  %dict_key_tag_ptr2007.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base2006.i, i64 %103
  %dict_key_tag2008.i.1 = load i32, ptr %dict_key_tag_ptr2007.i.1, align 4
  %value_tag_eq2009.i.1 = icmp eq i32 %dict_key_tag2008.i.1, 4
  %value_eq2010.i.1 = fcmp oeq double %dict_key_value2004.i.1, 1.000000e+00
  %runtime_eq2011.i.1 = and i1 %value_eq2010.i.1, %value_tag_eq2009.i.1
  %dict_find_should_store2012.i.1 = and i1 %dict_find_not_found_yet2000.i.1, %runtime_eq2011.i.1
  %dict_find_next_result2013.i.1 = select i1 %dict_find_should_store2012.i.1, i32 %dict_find_next2015.i, i32 %dict_find_next_result2013.i
  %dict_find_next2015.i.1 = add nuw i32 %dict_find_next201524792483.i, 2
  %niter56.next.1 = add i32 %niter56, 2
  %niter56.ncmp.1.not = icmp eq i32 %niter56.next.1, %unroll_iter55
  br i1 %niter56.ncmp.1.not, label %dict_find_after1995.i.loopexit.unr-lcssa, label %dict_find_body1994.i

dict_find_after1995.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1994.i, %dict_find_body1994.lr.ph.i
  %dict_find_next_result2013.i.lcssa.ph = phi i32 [ undef, %dict_find_body1994.lr.ph.i ], [ %dict_find_next_result2013.i.1, %dict_find_body1994.i ]
  %dict_find_next201524792483.i.unr = phi i32 [ 0, %dict_find_body1994.lr.ph.i ], [ %dict_find_next2015.i.1, %dict_find_body1994.i ]
  %dict_find_next_result201324802482.i.unr = phi i32 [ -1, %dict_find_body1994.lr.ph.i ], [ %dict_find_next_result2013.i.1, %dict_find_body1994.i ]
  %lcmp.mod53.not = icmp eq i32 %xtraiter52, 0
  br i1 %lcmp.mod53.not, label %dict_find_after1995.i, label %dict_find_body1994.i.epil

dict_find_body1994.i.epil:                        ; preds = %dict_find_after1995.i.loopexit.unr-lcssa
  %dict_find_not_found_yet2000.i.epil = icmp eq i32 %dict_find_next_result201324802482.i.unr, -1
  %104 = sext i32 %dict_find_next201524792483.i.unr to i64
  %dict_key_value_ptr2003.i.epil = getelementptr inbounds double, ptr %dict_key_values_base2002.i, i64 %104
  %dict_key_value2004.i.epil = load double, ptr %dict_key_value_ptr2003.i.epil, align 8
  %dict_key_tag_ptr2007.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base2006.i, i64 %104
  %dict_key_tag2008.i.epil = load i32, ptr %dict_key_tag_ptr2007.i.epil, align 4
  %value_tag_eq2009.i.epil = icmp eq i32 %dict_key_tag2008.i.epil, 4
  %value_eq2010.i.epil = fcmp oeq double %dict_key_value2004.i.epil, 1.000000e+00
  %runtime_eq2011.i.epil = and i1 %value_eq2010.i.epil, %value_tag_eq2009.i.epil
  %dict_find_should_store2012.i.epil = and i1 %dict_find_not_found_yet2000.i.epil, %runtime_eq2011.i.epil
  %dict_find_next_result2013.i.epil = select i1 %dict_find_should_store2012.i.epil, i32 %dict_find_next201524792483.i.unr, i32 %dict_find_next_result201324802482.i.unr
  br label %dict_find_after1995.i

dict_find_after1995.i:                            ; preds = %dict_find_body1994.i.epil, %dict_find_after1995.i.loopexit.unr-lcssa, %print_after1795.i
  %dict_find_next_result20132480.lcssa.i = phi i32 [ -1, %print_after1795.i ], [ %dict_find_next_result2013.i.lcssa.ph, %dict_find_after1995.i.loopexit.unr-lcssa ], [ %dict_find_next_result2013.i.epil, %dict_find_body1994.i.epil ]
  %dict_values_base2018.i = load ptr, ptr %dict_values_slot1558.i, align 8
  %105 = sext i32 %dict_find_next_result20132480.lcssa.i to i64
  %dict_value_ptr2019.i = getelementptr inbounds double, ptr %dict_values_base2018.i, i64 %105
  %dict_value_tags_base2021.i = load ptr, ptr %dict_value_tags_slot1559.i, align 8
  %dict_value_tag_ptr2022.i = getelementptr inbounds i32, ptr %dict_value_tags_base2021.i, i64 %105
  %dict_value2023.i = load double, ptr %dict_value_ptr2019.i, align 8
  %dict_value_tag2024.i = load i32, ptr %dict_value_tag_ptr2022.i, align 4
  switch i32 %dict_value_tag2024.i, label %print_number2040.i [
    i32 1, label %print_bool2035.i
    i32 5, label %print_list2037.i
    i32 7, label %print_tuple2038.i
    i32 6, label %print_dict2039.i
    i32 4, label %print_string2036.i
  ]

print_bool2035.i:                                 ; preds = %dict_find_after1995.i
  %bool_true2051.i = fcmp ueq double %dict_value2023.i, 0.000000e+00
  br i1 %bool_true2051.i, label %print_false2053.i, label %print_true2052.i

print_string2036.i:                               ; preds = %dict_find_after1995.i
  %string_id2056.i = fptoui double %dict_value2023.i to i32
  switch i32 %string_id2056.i, label %py_main.exit [
    i32 0, label %print_string_02058.i
    i32 1, label %print_string_12059.i
  ]

print_list2037.i:                                 ; preds = %dict_find_after1995.i
  %putchar2364.i = tail call i32 @putchar(i32 91)
  %list_len_id2063.i = fptoui double %dict_value2023.i to i32
  %106 = sext i32 %list_len_id2063.i to i64
  %list_length_ptr2064.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %106
  %list_len2065.i = load i32, ptr %list_length_ptr2064.i, align 4
  %print_list_keep_going20712490.not.i = icmp eq i32 %list_len2065.i, 0
  br i1 %print_list_keep_going20712490.not.i, label %print_list_after2069.i, label %print_list_body2068.lr.ph.i

print_list_body2068.lr.ph.i:                      ; preds = %print_list2037.i
  %list_value_base_slot2078.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %106
  %list_value_base2079.peel.i = load ptr, ptr %list_value_base_slot2078.i, align 8
  %list_value2084.peel.i = load double, ptr %list_value_base2079.peel.i, align 8
  %print_inline_number_call2086.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value2084.peel.i)
  %print_list_keep_going2071.peel.not.i = icmp eq i32 %list_len2065.i, 1
  br i1 %print_list_keep_going2071.peel.not.i, label %print_list_after2069.i, label %print_list_body2068.i

print_tuple2038.i:                                ; preds = %dict_find_after1995.i
  %putchar2360.i = tail call i32 @putchar(i32 40)
  %list_len_id2091.i = fptoui double %dict_value2023.i to i32
  %107 = sext i32 %list_len_id2091.i to i64
  %list_length_ptr2092.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %107
  %list_len2093.i = load i32, ptr %list_length_ptr2092.i, align 4
  %cond2520.i = icmp eq i32 %list_len2093.i, 0
  br i1 %cond2520.i, label %print_tuple_close2118.i, label %print_list_body2096.lr.ph.i

print_list_body2096.lr.ph.i:                      ; preds = %print_tuple2038.i
  %list_value_base_slot2106.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %107
  %list_value_base2107.peel.i = load ptr, ptr %list_value_base_slot2106.i, align 8
  %list_value2112.peel.i = load double, ptr %list_value_base2107.peel.i, align 8
  %print_inline_number_call2114.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value2112.peel.i)
  %cond2521.i = icmp eq i32 %list_len2093.i, 1
  br i1 %cond2521.i, label %print_tuple_single_comma2117.i, label %print_list_body2096.i

print_dict2039.i:                                 ; preds = %dict_find_after1995.i
  %putchar2357.i = tail call i32 @putchar(i32 123)
  %dict_len_id2123.i = fptoui double %dict_value2023.i to i32
  %108 = sext i32 %dict_len_id2123.i to i64
  %dict_length_ptr2124.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %108
  %dict_len2125.i = load i32, ptr %dict_length_ptr2124.i, align 4
  %print_dict_keep_going21322486.not.i = icmp eq i32 %dict_len2125.i, 0
  br i1 %print_dict_keep_going21322486.not.i, label %print_dict_after2130.i, label %print_dict_body2129.lr.ph.i

print_dict_body2129.lr.ph.i:                      ; preds = %print_dict2039.i
  %dict_key_values_slot2138.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %108
  %dict_values_slot2146.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %108
  %dict_key_values_base2139.peel.i = load ptr, ptr %dict_key_values_slot2138.i, align 8
  %print_dict_key2141.peel.i = load double, ptr %dict_key_values_base2139.peel.i, align 8
  %dict_values_base2147.peel.i = load ptr, ptr %dict_values_slot2146.i, align 8
  %print_dict_value2149.peel.i = load double, ptr %dict_values_base2147.peel.i, align 8
  %print_inline_number_call2154.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key2141.peel.i)
  %print_dict_colon2155.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call2156.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value2149.peel.i)
  %print_dict_keep_going2132.peel.not.i = icmp eq i32 %dict_len2125.i, 1
  br i1 %print_dict_keep_going2132.peel.not.i, label %print_dict_after2130.i, label %print_dict_body2129.i

print_number2040.i:                               ; preds = %dict_find_after1995.i
  %print_number_call2160.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.146, double %dict_value2023.i)
  br label %py_main.exit

print_true2052.i:                                 ; preds = %print_bool2035.i
  %puts2368.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.188)
  br label %py_main.exit

print_false2053.i:                                ; preds = %print_bool2035.i
  %puts2367.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.187)
  br label %py_main.exit

print_string_02058.i:                             ; preds = %print_string2036.i
  %puts2356.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.183)
  br label %py_main.exit

print_string_12059.i:                             ; preds = %print_string2036.i
  %puts2355.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.182)
  br label %py_main.exit

print_list_body2068.i:                            ; preds = %print_list_body2068.lr.ph.i, %print_list_body2068.i
  %storemerge23652491.i = phi i32 [ %print_list_next2088.i, %print_list_body2068.i ], [ 1, %print_list_body2068.lr.ph.i ]
  %print_list_comma_call2076.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base2079.i = load ptr, ptr %list_value_base_slot2078.i, align 8
  %109 = sext i32 %storemerge23652491.i to i64
  %list_value_ptr2080.i = getelementptr inbounds double, ptr %list_value_base2079.i, i64 %109
  %list_value2084.i = load double, ptr %list_value_ptr2080.i, align 8
  %print_inline_number_call2086.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value2084.i)
  %print_list_next2088.i = add nuw i32 %storemerge23652491.i, 1
  %print_list_keep_going2071.i = icmp ult i32 %print_list_next2088.i, %list_len2065.i
  br i1 %print_list_keep_going2071.i, label %print_list_body2068.i, label %print_list_after2069.i, !llvm.loop !17

print_list_after2069.i:                           ; preds = %print_list_body2068.i, %print_list_body2068.lr.ph.i, %print_list2037.i
  %puts2366.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.186)
  br label %py_main.exit

print_list_body2096.i:                            ; preds = %print_list_body2096.lr.ph.i, %print_list_body2096.i
  %storemerge23612489.i = phi i32 [ %print_list_next2116.i, %print_list_body2096.i ], [ 1, %print_list_body2096.lr.ph.i ]
  %print_list_comma_call2104.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %list_value_base2107.i = load ptr, ptr %list_value_base_slot2106.i, align 8
  %110 = sext i32 %storemerge23612489.i to i64
  %list_value_ptr2108.i = getelementptr inbounds double, ptr %list_value_base2107.i, i64 %110
  %list_value2112.i = load double, ptr %list_value_ptr2108.i, align 8
  %print_inline_number_call2114.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %list_value2112.i)
  %print_list_next2116.i = add nuw i32 %storemerge23612489.i, 1
  %print_list_keep_going2099.i = icmp ult i32 %print_list_next2116.i, %list_len2093.i
  br i1 %print_list_keep_going2099.i, label %print_list_body2096.i, label %print_tuple_close2118.i, !llvm.loop !18

print_tuple_single_comma2117.i:                   ; preds = %print_list_body2096.lr.ph.i
  %putchar2362.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close2118.i

print_tuple_close2118.i:                          ; preds = %print_list_body2096.i, %print_tuple_single_comma2117.i, %print_tuple2038.i
  %puts2363.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.185)
  br label %py_main.exit

print_dict_body2129.i:                            ; preds = %print_dict_body2129.lr.ph.i, %print_dict_body2129.i
  %storemerge23582487.i = phi i32 [ %print_dict_next2158.i, %print_dict_body2129.i ], [ 1, %print_dict_body2129.lr.ph.i ]
  %print_dict_comma_call2137.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.141)
  %dict_key_values_base2139.i = load ptr, ptr %dict_key_values_slot2138.i, align 8
  %111 = sext i32 %storemerge23582487.i to i64
  %dict_key_value_ptr2140.i = getelementptr inbounds double, ptr %dict_key_values_base2139.i, i64 %111
  %print_dict_key2141.i = load double, ptr %dict_key_value_ptr2140.i, align 8
  %dict_values_base2147.i = load ptr, ptr %dict_values_slot2146.i, align 8
  %dict_value_ptr2148.i = getelementptr inbounds double, ptr %dict_values_base2147.i, i64 %111
  %print_dict_value2149.i = load double, ptr %dict_value_ptr2148.i, align 8
  %print_inline_number_call2154.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_key2141.i)
  %print_dict_colon2155.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.143)
  %print_inline_number_call2156.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.144, double %print_dict_value2149.i)
  %print_dict_next2158.i = add nuw i32 %storemerge23582487.i, 1
  %print_dict_keep_going2132.i = icmp ult i32 %print_dict_next2158.i, %dict_len2125.i
  br i1 %print_dict_keep_going2132.i, label %print_dict_body2129.i, label %print_dict_after2130.i, !llvm.loop !19

print_dict_after2130.i:                           ; preds = %print_dict_body2129.i, %print_dict_body2129.lr.ph.i, %print_dict2039.i
  %puts2359.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.184)
  br label %py_main.exit

py_main.exit:                                     ; preds = %print_string2036.i, %print_number2040.i, %print_true2052.i, %print_false2053.i, %print_string_02058.i, %print_string_12059.i, %print_list_after2069.i, %print_tuple_close2118.i, %print_dict_after2130.i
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
