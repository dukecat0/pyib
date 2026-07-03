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
@dict_comma.102 = private unnamed_addr constant [3 x i8] c", \00", align 1
@dict_colon.104 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.105 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.107 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.138 = private unnamed_addr constant [2 x i8] c"b\00", align 1
@str.139 = private unnamed_addr constant [2 x i8] c"a\00", align 1
@str.140 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.141 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.142 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.143 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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
  %dict_find_keep_going2248.not.i = icmp eq i32 %dict_len.i, 0
  br i1 %dict_find_keep_going2248.not.i, label %dict_find_after.i, label %dict_find_body.i.preheader

dict_find_body.i.preheader:                       ; preds = %list_grow_after20.i
  %xtraiter = and i32 %dict_len.i, 1
  %4 = icmp eq i32 %dict_len.i, 1
  br i1 %4, label %dict_find_after.i.loopexit.unr-lcssa, label %dict_find_body.i.preheader.new

dict_find_body.i.preheader.new:                   ; preds = %dict_find_body.i.preheader
  %unroll_iter = and i32 %dict_len.i, -2
  br label %dict_find_body.i

dict_find_body.i:                                 ; preds = %dict_find_body.i, %dict_find_body.i.preheader.new
  %dict_find_next22462250.i = phi i32 [ 0, %dict_find_body.i.preheader.new ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result22472249.i = phi i32 [ -1, %dict_find_body.i.preheader.new ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %niter = phi i32 [ 0, %dict_find_body.i.preheader.new ], [ %niter.next.1, %dict_find_body.i ]
  %dict_find_not_found_yet.i = icmp eq i32 %dict_find_next_result22472249.i, -1
  %5 = sext i32 %dict_find_next22462250.i to i64
  %dict_key_value_ptr.i = getelementptr inbounds double, ptr %dict_key_values_alloc.i, i64 %5
  %dict_key_value.i = load double, ptr %dict_key_value_ptr.i, align 8
  %dict_key_tag_ptr.i = getelementptr inbounds i32, ptr %dict_key_tags_alloc.i, i64 %5
  %dict_key_tag.i = load i32, ptr %dict_key_tag_ptr.i, align 4
  %value_tag_eq.i = icmp eq i32 %dict_key_tag.i, %list_tag.i
  %value_eq.i = fcmp oeq double %dict_key_value.i, %list_value.i
  %runtime_eq.i = and i1 %value_eq.i, %value_tag_eq.i
  %dict_find_should_store.i = and i1 %dict_find_not_found_yet.i, %runtime_eq.i
  %dict_find_next_result.i = select i1 %dict_find_should_store.i, i32 %dict_find_next22462250.i, i32 %dict_find_next_result22472249.i
  %dict_find_next.i = or disjoint i32 %dict_find_next22462250.i, 1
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
  %dict_find_next.i.1 = add nuw i32 %dict_find_next22462250.i, 2
  %niter.next.1 = add i32 %niter, 2
  %niter.ncmp.1.not = icmp eq i32 %niter.next.1, %unroll_iter
  br i1 %niter.ncmp.1.not, label %dict_find_after.i.loopexit.unr-lcssa, label %dict_find_body.i

dict_find_after.i.loopexit.unr-lcssa:             ; preds = %dict_find_body.i, %dict_find_body.i.preheader
  %dict_find_next_result.i.lcssa.ph = phi i32 [ undef, %dict_find_body.i.preheader ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %dict_find_next22462250.i.unr = phi i32 [ 0, %dict_find_body.i.preheader ], [ %dict_find_next.i.1, %dict_find_body.i ]
  %dict_find_next_result22472249.i.unr = phi i32 [ -1, %dict_find_body.i.preheader ], [ %dict_find_next_result.i.1, %dict_find_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %dict_find_after.i, label %dict_find_body.i.epil

dict_find_body.i.epil:                            ; preds = %dict_find_after.i.loopexit.unr-lcssa
  %dict_find_not_found_yet.i.epil = icmp eq i32 %dict_find_next_result22472249.i.unr, -1
  %7 = sext i32 %dict_find_next22462250.i.unr to i64
  %dict_key_value_ptr.i.epil = getelementptr inbounds double, ptr %dict_key_values_alloc.i, i64 %7
  %dict_key_value.i.epil = load double, ptr %dict_key_value_ptr.i.epil, align 8
  %dict_key_tag_ptr.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_alloc.i, i64 %7
  %dict_key_tag.i.epil = load i32, ptr %dict_key_tag_ptr.i.epil, align 4
  %value_tag_eq.i.epil = icmp eq i32 %dict_key_tag.i.epil, %list_tag.i
  %value_eq.i.epil = fcmp oeq double %dict_key_value.i.epil, %list_value.i
  %runtime_eq.i.epil = and i1 %value_eq.i.epil, %value_tag_eq.i.epil
  %dict_find_should_store.i.epil = and i1 %dict_find_not_found_yet.i.epil, %runtime_eq.i.epil
  %dict_find_next_result.i.epil = select i1 %dict_find_should_store.i.epil, i32 %dict_find_next22462250.i.unr, i32 %dict_find_next_result22472249.i.unr
  br label %dict_find_after.i

dict_find_after.i:                                ; preds = %dict_find_body.i.epil, %dict_find_after.i.loopexit.unr-lcssa, %list_grow_after20.i
  %dict_find_next_result2247.lcssa.i = phi i32 [ -1, %list_grow_after20.i ], [ %dict_find_next_result.i.lcssa.ph, %dict_find_after.i.loopexit.unr-lcssa ], [ %dict_find_next_result.i.epil, %dict_find_body.i.epil ]
  %dict_not_found.i = icmp eq i32 %dict_find_next_result2247.lcssa.i, -1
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
  %dict_store_index.i = select i1 %dict_not_found.i, i32 %dict_len.i, i32 %dict_find_next_result2247.lcssa.i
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
  %dict_find_keep_going1052254.not.i = icmp eq i32 %dict_next_len.i, 0
  br i1 %dict_find_keep_going1052254.not.i, label %dict_find_after103.i, label %dict_find_body102.i.preheader

dict_find_body102.i.preheader:                    ; preds = %dict_grow_after.i
  %9 = add i32 %dict_len.i, %dict_len_inc.i
  %xtraiter2 = and i32 %dict_next_len.i, 1
  %10 = icmp eq i32 %9, 1
  br i1 %10, label %dict_find_after103.i.loopexit.unr-lcssa, label %dict_find_body102.i.preheader.new

dict_find_body102.i.preheader.new:                ; preds = %dict_find_body102.i.preheader
  %unroll_iter5 = and i32 %dict_next_len.i, -2
  br label %dict_find_body102.i

dict_find_body102.i:                              ; preds = %dict_find_body102.i, %dict_find_body102.i.preheader.new
  %dict_find_next12322522256.i = phi i32 [ 0, %dict_find_body102.i.preheader.new ], [ %dict_find_next123.i.1, %dict_find_body102.i ]
  %dict_find_next_result12122532255.i = phi i32 [ -1, %dict_find_body102.i.preheader.new ], [ %dict_find_next_result121.i.1, %dict_find_body102.i ]
  %niter6 = phi i32 [ 0, %dict_find_body102.i.preheader.new ], [ %niter6.next.1, %dict_find_body102.i ]
  %dict_find_not_found_yet108.i = icmp eq i32 %dict_find_next_result12122532255.i, -1
  %11 = sext i32 %dict_find_next12322522256.i to i64
  %dict_key_value_ptr111.i = getelementptr inbounds double, ptr %dict_key_values_base80.i, i64 %11
  %dict_key_value112.i = load double, ptr %dict_key_value_ptr111.i, align 8
  %dict_key_tag_ptr115.i = getelementptr inbounds i32, ptr %dict_key_tags_base83.i, i64 %11
  %dict_key_tag116.i = load i32, ptr %dict_key_tag_ptr115.i, align 4
  %value_tag_eq117.i = icmp eq i32 %dict_key_tag116.i, %list_tag95.i
  %value_eq118.i = fcmp oeq double %dict_key_value112.i, %list_value94.i
  %runtime_eq119.i = and i1 %value_eq118.i, %value_tag_eq117.i
  %dict_find_should_store120.i = and i1 %dict_find_not_found_yet108.i, %runtime_eq119.i
  %dict_find_next_result121.i = select i1 %dict_find_should_store120.i, i32 %dict_find_next12322522256.i, i32 %dict_find_next_result12122532255.i
  %dict_find_next123.i = or disjoint i32 %dict_find_next12322522256.i, 1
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
  %dict_find_next123.i.1 = add nuw i32 %dict_find_next12322522256.i, 2
  %niter6.next.1 = add i32 %niter6, 2
  %niter6.ncmp.1.not = icmp eq i32 %niter6.next.1, %unroll_iter5
  br i1 %niter6.ncmp.1.not, label %dict_find_after103.i.loopexit.unr-lcssa, label %dict_find_body102.i

dict_find_after103.i.loopexit.unr-lcssa:          ; preds = %dict_find_body102.i, %dict_find_body102.i.preheader
  %dict_find_next_result121.i.lcssa.ph = phi i32 [ undef, %dict_find_body102.i.preheader ], [ %dict_find_next_result121.i.1, %dict_find_body102.i ]
  %dict_find_next12322522256.i.unr = phi i32 [ 0, %dict_find_body102.i.preheader ], [ %dict_find_next123.i.1, %dict_find_body102.i ]
  %dict_find_next_result12122532255.i.unr = phi i32 [ -1, %dict_find_body102.i.preheader ], [ %dict_find_next_result121.i.1, %dict_find_body102.i ]
  %lcmp.mod3.not = icmp eq i32 %xtraiter2, 0
  br i1 %lcmp.mod3.not, label %dict_find_after103.i, label %dict_find_body102.i.epil

dict_find_body102.i.epil:                         ; preds = %dict_find_after103.i.loopexit.unr-lcssa
  %dict_find_not_found_yet108.i.epil = icmp eq i32 %dict_find_next_result12122532255.i.unr, -1
  %13 = sext i32 %dict_find_next12322522256.i.unr to i64
  %dict_key_value_ptr111.i.epil = getelementptr inbounds double, ptr %dict_key_values_base80.i, i64 %13
  %dict_key_value112.i.epil = load double, ptr %dict_key_value_ptr111.i.epil, align 8
  %dict_key_tag_ptr115.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base83.i, i64 %13
  %dict_key_tag116.i.epil = load i32, ptr %dict_key_tag_ptr115.i.epil, align 4
  %value_tag_eq117.i.epil = icmp eq i32 %dict_key_tag116.i.epil, %list_tag95.i
  %value_eq118.i.epil = fcmp oeq double %dict_key_value112.i.epil, %list_value94.i
  %runtime_eq119.i.epil = and i1 %value_eq118.i.epil, %value_tag_eq117.i.epil
  %dict_find_should_store120.i.epil = and i1 %dict_find_not_found_yet108.i.epil, %runtime_eq119.i.epil
  %dict_find_next_result121.i.epil = select i1 %dict_find_should_store120.i.epil, i32 %dict_find_next12322522256.i.unr, i32 %dict_find_next_result12122532255.i.unr
  br label %dict_find_after103.i

dict_find_after103.i:                             ; preds = %dict_find_body102.i.epil, %dict_find_after103.i.loopexit.unr-lcssa, %dict_grow_after.i
  %dict_find_next_result1212253.lcssa.i = phi i32 [ -1, %dict_grow_after.i ], [ %dict_find_next_result121.i.lcssa.ph, %dict_find_after103.i.loopexit.unr-lcssa ], [ %dict_find_next_result121.i.epil, %dict_find_body102.i.epil ]
  %dict_not_found125.i = icmp eq i32 %dict_find_next_result1212253.lcssa.i, -1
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
  %dict_store_index146.i = select i1 %dict_not_found125.i, i32 %dict_next_len.i, i32 %dict_find_next_result1212253.lcssa.i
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
  %dict_find_keep_going1992261.not.i = icmp eq i32 %dict_next_len160.i, 0
  br i1 %dict_find_keep_going1992261.not.i, label %dict_find_after197.i, label %dict_find_body196.i.preheader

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
  %dict_find_next21722592263.i = phi i32 [ 0, %dict_find_body196.i.preheader.new ], [ %dict_find_next217.i.1, %dict_find_body196.i ]
  %dict_find_next_result21522602262.i = phi i32 [ -1, %dict_find_body196.i.preheader.new ], [ %dict_find_next_result215.i.1, %dict_find_body196.i ]
  %niter11 = phi i32 [ 0, %dict_find_body196.i.preheader.new ], [ %niter11.next.1, %dict_find_body196.i ]
  %dict_find_not_found_yet202.i = icmp eq i32 %dict_find_next_result21522602262.i, -1
  %18 = sext i32 %dict_find_next21722592263.i to i64
  %dict_key_value_ptr205.i = getelementptr inbounds double, ptr %dict_key_values_base148.i, i64 %18
  %dict_key_value206.i = load double, ptr %dict_key_value_ptr205.i, align 8
  %dict_key_tag_ptr209.i = getelementptr inbounds i32, ptr %dict_key_tags_base151.i, i64 %18
  %dict_key_tag210.i = load i32, ptr %dict_key_tag_ptr209.i, align 4
  %value_tag_eq211.i = icmp eq i32 %dict_key_tag210.i, 0
  %value_eq212.i = fcmp oeq double %dict_key_value206.i, 1.000000e+00
  %runtime_eq213.i = and i1 %value_eq212.i, %value_tag_eq211.i
  %dict_find_should_store214.i = and i1 %dict_find_not_found_yet202.i, %runtime_eq213.i
  %dict_find_next_result215.i = select i1 %dict_find_should_store214.i, i32 %dict_find_next21722592263.i, i32 %dict_find_next_result21522602262.i
  %dict_find_next217.i = or disjoint i32 %dict_find_next21722592263.i, 1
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
  %dict_find_next217.i.1 = add nuw i32 %dict_find_next21722592263.i, 2
  %niter11.next.1 = add i32 %niter11, 2
  %niter11.ncmp.1.not = icmp eq i32 %niter11.next.1, %unroll_iter10
  br i1 %niter11.ncmp.1.not, label %dict_find_after197.i.loopexit.unr-lcssa, label %dict_find_body196.i

dict_find_after197.i.loopexit.unr-lcssa:          ; preds = %dict_find_body196.i, %dict_find_body196.i.preheader
  %dict_find_next_result215.i.lcssa.ph = phi i32 [ undef, %dict_find_body196.i.preheader ], [ %dict_find_next_result215.i.1, %dict_find_body196.i ]
  %dict_find_next21722592263.i.unr = phi i32 [ 0, %dict_find_body196.i.preheader ], [ %dict_find_next217.i.1, %dict_find_body196.i ]
  %dict_find_next_result21522602262.i.unr = phi i32 [ -1, %dict_find_body196.i.preheader ], [ %dict_find_next_result215.i.1, %dict_find_body196.i ]
  %lcmp.mod8.not = icmp eq i32 %xtraiter7, 0
  br i1 %lcmp.mod8.not, label %dict_find_after197.i, label %dict_find_body196.i.epil

dict_find_body196.i.epil:                         ; preds = %dict_find_after197.i.loopexit.unr-lcssa
  %dict_find_not_found_yet202.i.epil = icmp eq i32 %dict_find_next_result21522602262.i.unr, -1
  %20 = sext i32 %dict_find_next21722592263.i.unr to i64
  %dict_key_value_ptr205.i.epil = getelementptr inbounds double, ptr %dict_key_values_base148.i, i64 %20
  %dict_key_value206.i.epil = load double, ptr %dict_key_value_ptr205.i.epil, align 8
  %dict_key_tag_ptr209.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base151.i, i64 %20
  %dict_key_tag210.i.epil = load i32, ptr %dict_key_tag_ptr209.i.epil, align 4
  %value_tag_eq211.i.epil = icmp eq i32 %dict_key_tag210.i.epil, 0
  %value_eq212.i.epil = fcmp oeq double %dict_key_value206.i.epil, 1.000000e+00
  %runtime_eq213.i.epil = and i1 %value_eq212.i.epil, %value_tag_eq211.i.epil
  %dict_find_should_store214.i.epil = and i1 %dict_find_not_found_yet202.i.epil, %runtime_eq213.i.epil
  %dict_find_next_result215.i.epil = select i1 %dict_find_should_store214.i.epil, i32 %dict_find_next21722592263.i.unr, i32 %dict_find_next_result21522602262.i.unr
  br label %dict_find_after197.i

dict_find_after197.i:                             ; preds = %dict_find_body196.i.epil, %dict_find_after197.i.loopexit.unr-lcssa, %dict_grow_after130.i
  %dict_find_next_result2152260.lcssa.i = phi i32 [ -1, %dict_grow_after130.i ], [ %dict_find_next_result215.i.lcssa.ph, %dict_find_after197.i.loopexit.unr-lcssa ], [ %dict_find_next_result215.i.epil, %dict_find_body196.i.epil ]
  %21 = sext i32 %dict_find_next_result2152260.lcssa.i to i64
  %dict_value_ptr221.i = getelementptr inbounds double, ptr %dict_values_base154.i, i64 %21
  %dict_value_tag_ptr224.i = getelementptr inbounds i32, ptr %dict_value_tags_base157.i, i64 %21
  %dict_value.i = load double, ptr %dict_value_ptr221.i, align 8
  %dict_value_tag.i = load i32, ptr %dict_value_tag_ptr224.i, align 4
  switch i32 %dict_value_tag.i, label %print_number.i [
    i32 1, label %print_bool.i
    i32 5, label %print_list.i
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
  %putchar2186.i = tail call i32 @putchar(i32 91)
  %list_len_id.i = fptoui double %dict_value.i to i32
  %22 = sext i32 %list_len_id.i to i64
  %list_length_ptr236.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %22
  %list_len237.i = load i32, ptr %list_length_ptr236.i, align 4
  %print_list_keep_going2268.not.i = icmp eq i32 %list_len237.i, 0
  br i1 %print_list_keep_going2268.not.i, label %print_list_after.i, label %print_list_body.lr.ph.i

print_list_body.lr.ph.i:                          ; preds = %print_list.i
  %list_value_base_slot240.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %22
  %list_value_base241.peel.i = load ptr, ptr %list_value_base_slot240.i, align 8
  %list_value246.peel.i = load double, ptr %list_value_base241.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value246.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len237.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_dict.i:                                     ; preds = %dict_find_after197.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %dict_len_id248.i = fptoui double %dict_value.i to i32
  %23 = sext i32 %dict_len_id248.i to i64
  %dict_length_ptr249.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %23
  %dict_len250.i = load i32, ptr %dict_length_ptr249.i, align 4
  %print_dict_keep_going2266.not.i = icmp eq i32 %dict_len250.i, 0
  br i1 %print_dict_keep_going2266.not.i, label %print_dict_after.i, label %print_dict_body.lr.ph.i

print_dict_body.lr.ph.i:                          ; preds = %print_dict.i
  %dict_key_values_slot252.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %23
  %dict_values_slot258.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %23
  %dict_key_values_base253.peel.i = load ptr, ptr %dict_key_values_slot252.i, align 8
  %print_dict_key.peel.i = load double, ptr %dict_key_values_base253.peel.i, align 8
  %dict_values_base259.peel.i = load ptr, ptr %dict_values_slot258.i, align 8
  %print_dict_value261.peel.i = load double, ptr %dict_values_base259.peel.i, align 8
  %print_inline_number_call265.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key.peel.i)
  %print_dict_colon.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call266.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value261.peel.i)
  %print_dict_keep_going.peel.not.i = icmp eq i32 %dict_len250.i, 1
  br i1 %print_dict_keep_going.peel.not.i, label %print_dict_after.i, label %print_dict_body.i

print_number.i:                                   ; preds = %dict_find_after197.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_dict_after.i, %print_list_after.i, %print_string_1.i, %print_string_0.i, %print_false.i, %print_true.i, %print_number.i, %print_string.i
  %dict_len302.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going3092272.not.i = icmp eq i32 %dict_len302.i, 0
  br i1 %dict_find_keep_going3092272.not.i, label %dict_find_after307.i, label %dict_find_body306.lr.ph.i

dict_find_body306.lr.ph.i:                        ; preds = %print_after.i
  %dict_key_values_base314.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base318.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %xtraiter12 = and i32 %dict_len302.i, 1
  %24 = icmp eq i32 %dict_len302.i, 1
  br i1 %24, label %dict_find_after307.i.loopexit.unr-lcssa, label %dict_find_body306.lr.ph.i.new

dict_find_body306.lr.ph.i.new:                    ; preds = %dict_find_body306.lr.ph.i
  %unroll_iter15 = and i32 %dict_len302.i, -2
  br label %dict_find_body306.i

print_true.i:                                     ; preds = %print_bool.i
  %puts2190.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts2189.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %print_after.i

print_string_0.i:                                 ; preds = %print_string.i
  %puts2184.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %print_after.i

print_string_1.i:                                 ; preds = %print_string.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_body.lr.ph.i, %print_list_body.i
  %storemerge21872269.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_body.lr.ph.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %list_value_base241.i = load ptr, ptr %list_value_base_slot240.i, align 8
  %25 = sext i32 %storemerge21872269.i to i64
  %list_value_ptr242.i = getelementptr inbounds double, ptr %list_value_base241.i, i64 %25
  %list_value246.i = load double, ptr %list_value_ptr242.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value246.i)
  %print_list_next.i = add nuw i32 %storemerge21872269.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len237.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_body.lr.ph.i, %print_list.i
  %puts2188.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %print_after.i

print_dict_body.i:                                ; preds = %print_dict_body.lr.ph.i, %print_dict_body.i
  %storemerge2267.i = phi i32 [ %print_dict_next.i, %print_dict_body.i ], [ 1, %print_dict_body.lr.ph.i ]
  %print_dict_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_values_base253.i = load ptr, ptr %dict_key_values_slot252.i, align 8
  %26 = sext i32 %storemerge2267.i to i64
  %dict_key_value_ptr254.i = getelementptr inbounds double, ptr %dict_key_values_base253.i, i64 %26
  %print_dict_key.i = load double, ptr %dict_key_value_ptr254.i, align 8
  %dict_values_base259.i = load ptr, ptr %dict_values_slot258.i, align 8
  %dict_value_ptr260.i = getelementptr inbounds double, ptr %dict_values_base259.i, i64 %26
  %print_dict_value261.i = load double, ptr %dict_value_ptr260.i, align 8
  %print_inline_number_call265.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key.i)
  %print_dict_colon.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call266.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value261.i)
  %print_dict_next.i = add nuw i32 %storemerge2267.i, 1
  %print_dict_keep_going.i = icmp ult i32 %print_dict_next.i, %dict_len250.i
  br i1 %print_dict_keep_going.i, label %print_dict_body.i, label %print_dict_after.i, !llvm.loop !2

print_dict_after.i:                               ; preds = %print_dict_body.i, %print_dict_body.lr.ph.i, %print_dict.i
  %puts2185.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %print_after.i

dict_find_body306.i:                              ; preds = %dict_find_body306.i, %dict_find_body306.lr.ph.i.new
  %dict_find_next32722702274.i = phi i32 [ 0, %dict_find_body306.lr.ph.i.new ], [ %dict_find_next327.i.1, %dict_find_body306.i ]
  %dict_find_next_result32522712273.i = phi i32 [ -1, %dict_find_body306.lr.ph.i.new ], [ %dict_find_next_result325.i.1, %dict_find_body306.i ]
  %niter16 = phi i32 [ 0, %dict_find_body306.lr.ph.i.new ], [ %niter16.next.1, %dict_find_body306.i ]
  %dict_find_not_found_yet312.i = icmp eq i32 %dict_find_next_result32522712273.i, -1
  %27 = sext i32 %dict_find_next32722702274.i to i64
  %dict_key_value_ptr315.i = getelementptr inbounds double, ptr %dict_key_values_base314.i, i64 %27
  %dict_key_value316.i = load double, ptr %dict_key_value_ptr315.i, align 8
  %dict_key_tag_ptr319.i = getelementptr inbounds i32, ptr %dict_key_tags_base318.i, i64 %27
  %dict_key_tag320.i = load i32, ptr %dict_key_tag_ptr319.i, align 4
  %value_tag_eq321.i = icmp eq i32 %dict_key_tag320.i, 0
  %value_eq322.i = fcmp oeq double %dict_key_value316.i, 2.000000e+00
  %runtime_eq323.i = and i1 %value_eq322.i, %value_tag_eq321.i
  %dict_find_should_store324.i = and i1 %dict_find_not_found_yet312.i, %runtime_eq323.i
  %dict_find_next_result325.i = select i1 %dict_find_should_store324.i, i32 %dict_find_next32722702274.i, i32 %dict_find_next_result32522712273.i
  %dict_find_next327.i = or disjoint i32 %dict_find_next32722702274.i, 1
  %dict_find_not_found_yet312.i.1 = icmp eq i32 %dict_find_next_result325.i, -1
  %28 = sext i32 %dict_find_next327.i to i64
  %dict_key_value_ptr315.i.1 = getelementptr inbounds double, ptr %dict_key_values_base314.i, i64 %28
  %dict_key_value316.i.1 = load double, ptr %dict_key_value_ptr315.i.1, align 8
  %dict_key_tag_ptr319.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base318.i, i64 %28
  %dict_key_tag320.i.1 = load i32, ptr %dict_key_tag_ptr319.i.1, align 4
  %value_tag_eq321.i.1 = icmp eq i32 %dict_key_tag320.i.1, 0
  %value_eq322.i.1 = fcmp oeq double %dict_key_value316.i.1, 2.000000e+00
  %runtime_eq323.i.1 = and i1 %value_eq322.i.1, %value_tag_eq321.i.1
  %dict_find_should_store324.i.1 = and i1 %dict_find_not_found_yet312.i.1, %runtime_eq323.i.1
  %dict_find_next_result325.i.1 = select i1 %dict_find_should_store324.i.1, i32 %dict_find_next327.i, i32 %dict_find_next_result325.i
  %dict_find_next327.i.1 = add nuw i32 %dict_find_next32722702274.i, 2
  %niter16.next.1 = add i32 %niter16, 2
  %niter16.ncmp.1.not = icmp eq i32 %niter16.next.1, %unroll_iter15
  br i1 %niter16.ncmp.1.not, label %dict_find_after307.i.loopexit.unr-lcssa, label %dict_find_body306.i

dict_find_after307.i.loopexit.unr-lcssa:          ; preds = %dict_find_body306.i, %dict_find_body306.lr.ph.i
  %dict_find_next_result325.i.lcssa.ph = phi i32 [ undef, %dict_find_body306.lr.ph.i ], [ %dict_find_next_result325.i.1, %dict_find_body306.i ]
  %dict_find_next32722702274.i.unr = phi i32 [ 0, %dict_find_body306.lr.ph.i ], [ %dict_find_next327.i.1, %dict_find_body306.i ]
  %dict_find_next_result32522712273.i.unr = phi i32 [ -1, %dict_find_body306.lr.ph.i ], [ %dict_find_next_result325.i.1, %dict_find_body306.i ]
  %lcmp.mod13.not = icmp eq i32 %xtraiter12, 0
  br i1 %lcmp.mod13.not, label %dict_find_after307.i, label %dict_find_body306.i.epil

dict_find_body306.i.epil:                         ; preds = %dict_find_after307.i.loopexit.unr-lcssa
  %dict_find_not_found_yet312.i.epil = icmp eq i32 %dict_find_next_result32522712273.i.unr, -1
  %29 = sext i32 %dict_find_next32722702274.i.unr to i64
  %dict_key_value_ptr315.i.epil = getelementptr inbounds double, ptr %dict_key_values_base314.i, i64 %29
  %dict_key_value316.i.epil = load double, ptr %dict_key_value_ptr315.i.epil, align 8
  %dict_key_tag_ptr319.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base318.i, i64 %29
  %dict_key_tag320.i.epil = load i32, ptr %dict_key_tag_ptr319.i.epil, align 4
  %value_tag_eq321.i.epil = icmp eq i32 %dict_key_tag320.i.epil, 0
  %value_eq322.i.epil = fcmp oeq double %dict_key_value316.i.epil, 2.000000e+00
  %runtime_eq323.i.epil = and i1 %value_eq322.i.epil, %value_tag_eq321.i.epil
  %dict_find_should_store324.i.epil = and i1 %dict_find_not_found_yet312.i.epil, %runtime_eq323.i.epil
  %dict_find_next_result325.i.epil = select i1 %dict_find_should_store324.i.epil, i32 %dict_find_next32722702274.i.unr, i32 %dict_find_next_result32522712273.i.unr
  br label %dict_find_after307.i

dict_find_after307.i:                             ; preds = %dict_find_body306.i.epil, %dict_find_after307.i.loopexit.unr-lcssa, %print_after.i
  %dict_find_next_result3252271.lcssa.i = phi i32 [ -1, %print_after.i ], [ %dict_find_next_result325.i.lcssa.ph, %dict_find_after307.i.loopexit.unr-lcssa ], [ %dict_find_next_result325.i.epil, %dict_find_body306.i.epil ]
  %dict_values_base330.i = load ptr, ptr %dict_values_slot.i, align 8
  %30 = sext i32 %dict_find_next_result3252271.lcssa.i to i64
  %dict_value_ptr331.i = getelementptr inbounds double, ptr %dict_values_base330.i, i64 %30
  %dict_value_tags_base333.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr334.i = getelementptr inbounds i32, ptr %dict_value_tags_base333.i, i64 %30
  %dict_value335.i = load double, ptr %dict_value_ptr331.i, align 8
  %dict_value_tag336.i = load i32, ptr %dict_value_tag_ptr334.i, align 4
  switch i32 %dict_value_tag336.i, label %print_number351.i [
    i32 1, label %print_bool347.i
    i32 5, label %print_list349.i
    i32 6, label %print_dict350.i
    i32 4, label %print_string348.i
  ]

print_bool347.i:                                  ; preds = %dict_find_after307.i
  %bool_true360.i = fcmp ueq double %dict_value335.i, 0.000000e+00
  br i1 %bool_true360.i, label %print_false362.i, label %print_true361.i

print_string348.i:                                ; preds = %dict_find_after307.i
  %string_id365.i = fptoui double %dict_value335.i to i32
  switch i32 %string_id365.i, label %print_after352.i [
    i32 0, label %print_string_0367.i
    i32 1, label %print_string_1368.i
  ]

print_list349.i:                                  ; preds = %dict_find_after307.i
  %putchar2196.i = tail call i32 @putchar(i32 91)
  %list_len_id372.i = fptoui double %dict_value335.i to i32
  %31 = sext i32 %list_len_id372.i to i64
  %list_length_ptr373.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %31
  %list_len374.i = load i32, ptr %list_length_ptr373.i, align 4
  %print_list_keep_going3802279.not.i = icmp eq i32 %list_len374.i, 0
  br i1 %print_list_keep_going3802279.not.i, label %print_list_after378.i, label %print_list_body377.lr.ph.i

print_list_body377.lr.ph.i:                       ; preds = %print_list349.i
  %list_value_base_slot387.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %31
  %list_value_base388.peel.i = load ptr, ptr %list_value_base_slot387.i, align 8
  %list_value393.peel.i = load double, ptr %list_value_base388.peel.i, align 8
  %print_inline_number_call395.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value393.peel.i)
  %print_list_keep_going380.peel.not.i = icmp eq i32 %list_len374.i, 1
  br i1 %print_list_keep_going380.peel.not.i, label %print_list_after378.i, label %print_list_body377.i

print_dict350.i:                                  ; preds = %dict_find_after307.i
  %putchar2193.i = tail call i32 @putchar(i32 123)
  %dict_len_id400.i = fptoui double %dict_value335.i to i32
  %32 = sext i32 %dict_len_id400.i to i64
  %dict_length_ptr401.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %32
  %dict_len402.i = load i32, ptr %dict_length_ptr401.i, align 4
  %print_dict_keep_going4092277.not.i = icmp eq i32 %dict_len402.i, 0
  br i1 %print_dict_keep_going4092277.not.i, label %print_dict_after407.i, label %print_dict_body406.lr.ph.i

print_dict_body406.lr.ph.i:                       ; preds = %print_dict350.i
  %dict_key_values_slot415.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %32
  %dict_values_slot423.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %32
  %dict_key_values_base416.peel.i = load ptr, ptr %dict_key_values_slot415.i, align 8
  %print_dict_key418.peel.i = load double, ptr %dict_key_values_base416.peel.i, align 8
  %dict_values_base424.peel.i = load ptr, ptr %dict_values_slot423.i, align 8
  %print_dict_value426.peel.i = load double, ptr %dict_values_base424.peel.i, align 8
  %print_inline_number_call431.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key418.peel.i)
  %print_dict_colon432.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call433.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value426.peel.i)
  %print_dict_keep_going409.peel.not.i = icmp eq i32 %dict_len402.i, 1
  br i1 %print_dict_keep_going409.peel.not.i, label %print_dict_after407.i, label %print_dict_body406.i

print_number351.i:                                ; preds = %dict_find_after307.i
  %print_number_call437.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value335.i)
  br label %print_after352.i

print_after352.i:                                 ; preds = %print_dict_after407.i, %print_list_after378.i, %print_string_1368.i, %print_string_0367.i, %print_false362.i, %print_true361.i, %print_number351.i, %print_string348.i
  %dict_len482.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going4892283.not.i = icmp eq i32 %dict_len482.i, 0
  br i1 %dict_find_keep_going4892283.not.i, label %dict_find_after487.i, label %dict_find_body486.lr.ph.i

dict_find_body486.lr.ph.i:                        ; preds = %print_after352.i
  %dict_key_values_base494.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base498.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %xtraiter17 = and i32 %dict_len482.i, 1
  %33 = icmp eq i32 %dict_len482.i, 1
  br i1 %33, label %dict_find_after487.i.loopexit.unr-lcssa, label %dict_find_body486.lr.ph.i.new

dict_find_body486.lr.ph.i.new:                    ; preds = %dict_find_body486.lr.ph.i
  %unroll_iter20 = and i32 %dict_len482.i, -2
  br label %dict_find_body486.i

print_true361.i:                                  ; preds = %print_bool347.i
  %puts2200.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %print_after352.i

print_false362.i:                                 ; preds = %print_bool347.i
  %puts2199.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %print_after352.i

print_string_0367.i:                              ; preds = %print_string348.i
  %puts2192.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %print_after352.i

print_string_1368.i:                              ; preds = %print_string348.i
  %puts2191.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %print_after352.i

print_list_body377.i:                             ; preds = %print_list_body377.lr.ph.i, %print_list_body377.i
  %storemerge21972280.i = phi i32 [ %print_list_next397.i, %print_list_body377.i ], [ 1, %print_list_body377.lr.ph.i ]
  %print_list_comma_call385.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %list_value_base388.i = load ptr, ptr %list_value_base_slot387.i, align 8
  %34 = sext i32 %storemerge21972280.i to i64
  %list_value_ptr389.i = getelementptr inbounds double, ptr %list_value_base388.i, i64 %34
  %list_value393.i = load double, ptr %list_value_ptr389.i, align 8
  %print_inline_number_call395.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value393.i)
  %print_list_next397.i = add nuw i32 %storemerge21972280.i, 1
  %print_list_keep_going380.i = icmp ult i32 %print_list_next397.i, %list_len374.i
  br i1 %print_list_keep_going380.i, label %print_list_body377.i, label %print_list_after378.i, !llvm.loop !3

print_list_after378.i:                            ; preds = %print_list_body377.i, %print_list_body377.lr.ph.i, %print_list349.i
  %puts2198.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %print_after352.i

print_dict_body406.i:                             ; preds = %print_dict_body406.lr.ph.i, %print_dict_body406.i
  %storemerge21942278.i = phi i32 [ %print_dict_next435.i, %print_dict_body406.i ], [ 1, %print_dict_body406.lr.ph.i ]
  %print_dict_comma_call414.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_values_base416.i = load ptr, ptr %dict_key_values_slot415.i, align 8
  %35 = sext i32 %storemerge21942278.i to i64
  %dict_key_value_ptr417.i = getelementptr inbounds double, ptr %dict_key_values_base416.i, i64 %35
  %print_dict_key418.i = load double, ptr %dict_key_value_ptr417.i, align 8
  %dict_values_base424.i = load ptr, ptr %dict_values_slot423.i, align 8
  %dict_value_ptr425.i = getelementptr inbounds double, ptr %dict_values_base424.i, i64 %35
  %print_dict_value426.i = load double, ptr %dict_value_ptr425.i, align 8
  %print_inline_number_call431.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key418.i)
  %print_dict_colon432.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call433.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value426.i)
  %print_dict_next435.i = add nuw i32 %storemerge21942278.i, 1
  %print_dict_keep_going409.i = icmp ult i32 %print_dict_next435.i, %dict_len402.i
  br i1 %print_dict_keep_going409.i, label %print_dict_body406.i, label %print_dict_after407.i, !llvm.loop !4

print_dict_after407.i:                            ; preds = %print_dict_body406.i, %print_dict_body406.lr.ph.i, %print_dict350.i
  %puts2195.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %print_after352.i

dict_find_body486.i:                              ; preds = %dict_find_body486.i, %dict_find_body486.lr.ph.i.new
  %dict_find_next50722812285.i = phi i32 [ 0, %dict_find_body486.lr.ph.i.new ], [ %dict_find_next507.i.1, %dict_find_body486.i ]
  %dict_find_next_result50522822284.i = phi i32 [ -1, %dict_find_body486.lr.ph.i.new ], [ %dict_find_next_result505.i.1, %dict_find_body486.i ]
  %niter21 = phi i32 [ 0, %dict_find_body486.lr.ph.i.new ], [ %niter21.next.1, %dict_find_body486.i ]
  %dict_find_not_found_yet492.i = icmp eq i32 %dict_find_next_result50522822284.i, -1
  %36 = sext i32 %dict_find_next50722812285.i to i64
  %dict_key_value_ptr495.i = getelementptr inbounds double, ptr %dict_key_values_base494.i, i64 %36
  %dict_key_value496.i = load double, ptr %dict_key_value_ptr495.i, align 8
  %dict_key_tag_ptr499.i = getelementptr inbounds i32, ptr %dict_key_tags_base498.i, i64 %36
  %dict_key_tag500.i = load i32, ptr %dict_key_tag_ptr499.i, align 4
  %value_tag_eq501.i = icmp eq i32 %dict_key_tag500.i, 0
  %value_eq502.i = fcmp oeq double %dict_key_value496.i, 2.000000e+00
  %runtime_eq503.i = and i1 %value_eq502.i, %value_tag_eq501.i
  %dict_find_should_store504.i = and i1 %dict_find_not_found_yet492.i, %runtime_eq503.i
  %dict_find_next_result505.i = select i1 %dict_find_should_store504.i, i32 %dict_find_next50722812285.i, i32 %dict_find_next_result50522822284.i
  %dict_find_next507.i = or disjoint i32 %dict_find_next50722812285.i, 1
  %dict_find_not_found_yet492.i.1 = icmp eq i32 %dict_find_next_result505.i, -1
  %37 = sext i32 %dict_find_next507.i to i64
  %dict_key_value_ptr495.i.1 = getelementptr inbounds double, ptr %dict_key_values_base494.i, i64 %37
  %dict_key_value496.i.1 = load double, ptr %dict_key_value_ptr495.i.1, align 8
  %dict_key_tag_ptr499.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base498.i, i64 %37
  %dict_key_tag500.i.1 = load i32, ptr %dict_key_tag_ptr499.i.1, align 4
  %value_tag_eq501.i.1 = icmp eq i32 %dict_key_tag500.i.1, 0
  %value_eq502.i.1 = fcmp oeq double %dict_key_value496.i.1, 2.000000e+00
  %runtime_eq503.i.1 = and i1 %value_eq502.i.1, %value_tag_eq501.i.1
  %dict_find_should_store504.i.1 = and i1 %dict_find_not_found_yet492.i.1, %runtime_eq503.i.1
  %dict_find_next_result505.i.1 = select i1 %dict_find_should_store504.i.1, i32 %dict_find_next507.i, i32 %dict_find_next_result505.i
  %dict_find_next507.i.1 = add nuw i32 %dict_find_next50722812285.i, 2
  %niter21.next.1 = add i32 %niter21, 2
  %niter21.ncmp.1.not = icmp eq i32 %niter21.next.1, %unroll_iter20
  br i1 %niter21.ncmp.1.not, label %dict_find_after487.i.loopexit.unr-lcssa, label %dict_find_body486.i

dict_find_after487.i.loopexit.unr-lcssa:          ; preds = %dict_find_body486.i, %dict_find_body486.lr.ph.i
  %dict_find_next_result505.i.lcssa.ph = phi i32 [ undef, %dict_find_body486.lr.ph.i ], [ %dict_find_next_result505.i.1, %dict_find_body486.i ]
  %dict_find_next50722812285.i.unr = phi i32 [ 0, %dict_find_body486.lr.ph.i ], [ %dict_find_next507.i.1, %dict_find_body486.i ]
  %dict_find_next_result50522822284.i.unr = phi i32 [ -1, %dict_find_body486.lr.ph.i ], [ %dict_find_next_result505.i.1, %dict_find_body486.i ]
  %lcmp.mod18.not = icmp eq i32 %xtraiter17, 0
  br i1 %lcmp.mod18.not, label %dict_find_after487.i, label %dict_find_body486.i.epil

dict_find_body486.i.epil:                         ; preds = %dict_find_after487.i.loopexit.unr-lcssa
  %dict_find_not_found_yet492.i.epil = icmp eq i32 %dict_find_next_result50522822284.i.unr, -1
  %38 = sext i32 %dict_find_next50722812285.i.unr to i64
  %dict_key_value_ptr495.i.epil = getelementptr inbounds double, ptr %dict_key_values_base494.i, i64 %38
  %dict_key_value496.i.epil = load double, ptr %dict_key_value_ptr495.i.epil, align 8
  %dict_key_tag_ptr499.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base498.i, i64 %38
  %dict_key_tag500.i.epil = load i32, ptr %dict_key_tag_ptr499.i.epil, align 4
  %value_tag_eq501.i.epil = icmp eq i32 %dict_key_tag500.i.epil, 0
  %value_eq502.i.epil = fcmp oeq double %dict_key_value496.i.epil, 2.000000e+00
  %runtime_eq503.i.epil = and i1 %value_eq502.i.epil, %value_tag_eq501.i.epil
  %dict_find_should_store504.i.epil = and i1 %dict_find_not_found_yet492.i.epil, %runtime_eq503.i.epil
  %dict_find_next_result505.i.epil = select i1 %dict_find_should_store504.i.epil, i32 %dict_find_next50722812285.i.unr, i32 %dict_find_next_result50522822284.i.unr
  br label %dict_find_after487.i

dict_find_after487.i:                             ; preds = %dict_find_body486.i.epil, %dict_find_after487.i.loopexit.unr-lcssa, %print_after352.i
  %dict_find_next_result5052282.lcssa.i = phi i32 [ -1, %print_after352.i ], [ %dict_find_next_result505.i.lcssa.ph, %dict_find_after487.i.loopexit.unr-lcssa ], [ %dict_find_next_result505.i.epil, %dict_find_body486.i.epil ]
  %dict_not_found509.i = icmp eq i32 %dict_find_next_result5052282.lcssa.i, -1
  %dict_capacity511.i = load i32, ptr %dict_capacity_ptr.i, align 4
  %dict_needs_growth512.not.i = icmp ult i32 %dict_len482.i, %dict_capacity511.i
  br i1 %dict_needs_growth512.not.i, label %dict_grow_after514.i, label %dict_grow513.i

dict_grow513.i:                                   ; preds = %dict_find_after487.i
  %dict_capacity_doubled515.i = shl i32 %dict_capacity511.i, 1
  %dict_value_bytes516.i = shl i32 %dict_capacity511.i, 4
  %dict_tag_bytes517.i = shl i32 %dict_capacity511.i, 3
  %dict_key_values522.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_values523.i = tail call ptr @realloc(ptr %dict_key_values522.i, i32 %dict_value_bytes516.i)
  store ptr %dict_key_values523.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags524.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tags525.i = tail call ptr @realloc(ptr %dict_key_tags524.i, i32 %dict_tag_bytes517.i)
  store ptr %dict_key_tags525.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values526.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_values527.i = tail call ptr @realloc(ptr %dict_values526.i, i32 %dict_value_bytes516.i)
  store ptr %dict_values527.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags528.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tags529.i = tail call ptr @realloc(ptr %dict_value_tags528.i, i32 %dict_tag_bytes517.i)
  store ptr %dict_value_tags529.i, ptr %dict_value_tags_slot.i, align 8
  store i32 %dict_capacity_doubled515.i, ptr %dict_capacity_ptr.i, align 4
  br label %dict_grow_after514.i

dict_grow_after514.i:                             ; preds = %dict_grow513.i, %dict_find_after487.i
  %dict_store_index530.i = select i1 %dict_not_found509.i, i32 %dict_len482.i, i32 %dict_find_next_result5052282.lcssa.i
  %dict_key_values_base532.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %39 = sext i32 %dict_store_index530.i to i64
  %dict_key_value_ptr533.i = getelementptr inbounds double, ptr %dict_key_values_base532.i, i64 %39
  store double 2.000000e+00, ptr %dict_key_value_ptr533.i, align 8
  %dict_key_tags_base535.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tag_ptr536.i = getelementptr inbounds i32, ptr %dict_key_tags_base535.i, i64 %39
  store i32 0, ptr %dict_key_tag_ptr536.i, align 4
  %dict_values_base538.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_ptr539.i = getelementptr inbounds double, ptr %dict_values_base538.i, i64 %39
  store double 9.900000e+01, ptr %dict_value_ptr539.i, align 8
  %dict_value_tags_base541.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr542.i = getelementptr inbounds i32, ptr %dict_value_tags_base541.i, i64 %39
  store i32 0, ptr %dict_value_tag_ptr542.i, align 4
  %dict_len_inc543.i = zext i1 %dict_not_found509.i to i32
  %dict_next_len544.i = add i32 %dict_len482.i, %dict_len_inc543.i
  store i32 %dict_next_len544.i, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going5772290.not.i = icmp eq i32 %dict_next_len544.i, 0
  br i1 %dict_find_keep_going5772290.not.i, label %dict_find_after575.i, label %dict_find_body574.i.preheader

dict_find_body574.i.preheader:                    ; preds = %dict_grow_after514.i
  %40 = add i32 %dict_len482.i, %dict_len_inc543.i
  %xtraiter22 = and i32 %dict_next_len544.i, 1
  %41 = icmp eq i32 %40, 1
  br i1 %41, label %dict_find_after575.i.loopexit.unr-lcssa, label %dict_find_body574.i.preheader.new

dict_find_body574.i.preheader.new:                ; preds = %dict_find_body574.i.preheader
  %unroll_iter25 = and i32 %dict_next_len544.i, -2
  br label %dict_find_body574.i

dict_find_body574.i:                              ; preds = %dict_find_body574.i, %dict_find_body574.i.preheader.new
  %dict_find_next59522882292.i = phi i32 [ 0, %dict_find_body574.i.preheader.new ], [ %dict_find_next595.i.1, %dict_find_body574.i ]
  %dict_find_next_result59322892291.i = phi i32 [ -1, %dict_find_body574.i.preheader.new ], [ %dict_find_next_result593.i.1, %dict_find_body574.i ]
  %niter26 = phi i32 [ 0, %dict_find_body574.i.preheader.new ], [ %niter26.next.1, %dict_find_body574.i ]
  %dict_find_not_found_yet580.i = icmp eq i32 %dict_find_next_result59322892291.i, -1
  %42 = sext i32 %dict_find_next59522882292.i to i64
  %dict_key_value_ptr583.i = getelementptr inbounds double, ptr %dict_key_values_base532.i, i64 %42
  %dict_key_value584.i = load double, ptr %dict_key_value_ptr583.i, align 8
  %dict_key_tag_ptr587.i = getelementptr inbounds i32, ptr %dict_key_tags_base535.i, i64 %42
  %dict_key_tag588.i = load i32, ptr %dict_key_tag_ptr587.i, align 4
  %value_tag_eq589.i = icmp eq i32 %dict_key_tag588.i, 0
  %value_eq590.i = fcmp oeq double %dict_key_value584.i, 1.000000e+00
  %runtime_eq591.i = and i1 %value_eq590.i, %value_tag_eq589.i
  %dict_find_should_store592.i = and i1 %dict_find_not_found_yet580.i, %runtime_eq591.i
  %dict_find_next_result593.i = select i1 %dict_find_should_store592.i, i32 %dict_find_next59522882292.i, i32 %dict_find_next_result59322892291.i
  %dict_find_next595.i = or disjoint i32 %dict_find_next59522882292.i, 1
  %dict_find_not_found_yet580.i.1 = icmp eq i32 %dict_find_next_result593.i, -1
  %43 = sext i32 %dict_find_next595.i to i64
  %dict_key_value_ptr583.i.1 = getelementptr inbounds double, ptr %dict_key_values_base532.i, i64 %43
  %dict_key_value584.i.1 = load double, ptr %dict_key_value_ptr583.i.1, align 8
  %dict_key_tag_ptr587.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base535.i, i64 %43
  %dict_key_tag588.i.1 = load i32, ptr %dict_key_tag_ptr587.i.1, align 4
  %value_tag_eq589.i.1 = icmp eq i32 %dict_key_tag588.i.1, 0
  %value_eq590.i.1 = fcmp oeq double %dict_key_value584.i.1, 1.000000e+00
  %runtime_eq591.i.1 = and i1 %value_eq590.i.1, %value_tag_eq589.i.1
  %dict_find_should_store592.i.1 = and i1 %dict_find_not_found_yet580.i.1, %runtime_eq591.i.1
  %dict_find_next_result593.i.1 = select i1 %dict_find_should_store592.i.1, i32 %dict_find_next595.i, i32 %dict_find_next_result593.i
  %dict_find_next595.i.1 = add nuw i32 %dict_find_next59522882292.i, 2
  %niter26.next.1 = add i32 %niter26, 2
  %niter26.ncmp.1.not = icmp eq i32 %niter26.next.1, %unroll_iter25
  br i1 %niter26.ncmp.1.not, label %dict_find_after575.i.loopexit.unr-lcssa, label %dict_find_body574.i

dict_find_after575.i.loopexit.unr-lcssa:          ; preds = %dict_find_body574.i, %dict_find_body574.i.preheader
  %dict_find_next_result593.i.lcssa.ph = phi i32 [ undef, %dict_find_body574.i.preheader ], [ %dict_find_next_result593.i.1, %dict_find_body574.i ]
  %dict_find_next59522882292.i.unr = phi i32 [ 0, %dict_find_body574.i.preheader ], [ %dict_find_next595.i.1, %dict_find_body574.i ]
  %dict_find_next_result59322892291.i.unr = phi i32 [ -1, %dict_find_body574.i.preheader ], [ %dict_find_next_result593.i.1, %dict_find_body574.i ]
  %lcmp.mod23.not = icmp eq i32 %xtraiter22, 0
  br i1 %lcmp.mod23.not, label %dict_find_after575.i, label %dict_find_body574.i.epil

dict_find_body574.i.epil:                         ; preds = %dict_find_after575.i.loopexit.unr-lcssa
  %dict_find_not_found_yet580.i.epil = icmp eq i32 %dict_find_next_result59322892291.i.unr, -1
  %44 = sext i32 %dict_find_next59522882292.i.unr to i64
  %dict_key_value_ptr583.i.epil = getelementptr inbounds double, ptr %dict_key_values_base532.i, i64 %44
  %dict_key_value584.i.epil = load double, ptr %dict_key_value_ptr583.i.epil, align 8
  %dict_key_tag_ptr587.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base535.i, i64 %44
  %dict_key_tag588.i.epil = load i32, ptr %dict_key_tag_ptr587.i.epil, align 4
  %value_tag_eq589.i.epil = icmp eq i32 %dict_key_tag588.i.epil, 0
  %value_eq590.i.epil = fcmp oeq double %dict_key_value584.i.epil, 1.000000e+00
  %runtime_eq591.i.epil = and i1 %value_eq590.i.epil, %value_tag_eq589.i.epil
  %dict_find_should_store592.i.epil = and i1 %dict_find_not_found_yet580.i.epil, %runtime_eq591.i.epil
  %dict_find_next_result593.i.epil = select i1 %dict_find_should_store592.i.epil, i32 %dict_find_next59522882292.i.unr, i32 %dict_find_next_result59322892291.i.unr
  br label %dict_find_after575.i

dict_find_after575.i:                             ; preds = %dict_find_body574.i.epil, %dict_find_after575.i.loopexit.unr-lcssa, %dict_grow_after514.i
  %dict_find_next_result5932289.lcssa.i = phi i32 [ -1, %dict_grow_after514.i ], [ %dict_find_next_result593.i.lcssa.ph, %dict_find_after575.i.loopexit.unr-lcssa ], [ %dict_find_next_result593.i.epil, %dict_find_body574.i.epil ]
  %45 = sext i32 %dict_find_next_result5932289.lcssa.i to i64
  %dict_value_ptr599.i = getelementptr inbounds double, ptr %dict_values_base538.i, i64 %45
  %dict_value603.i = load double, ptr %dict_value_ptr599.i, align 8
  br i1 %dict_find_keep_going5772290.not.i, label %dict_find_after639.i, label %dict_find_body638.i.preheader

dict_find_body638.i.preheader:                    ; preds = %dict_find_after575.i
  %46 = add i32 %dict_len482.i, %dict_len_inc543.i
  %xtraiter27 = and i32 %dict_next_len544.i, 1
  %47 = icmp eq i32 %46, 1
  br i1 %47, label %dict_find_after639.i.loopexit.unr-lcssa, label %dict_find_body638.i.preheader.new

dict_find_body638.i.preheader.new:                ; preds = %dict_find_body638.i.preheader
  %unroll_iter30 = and i32 %dict_next_len544.i, -2
  br label %dict_find_body638.i

dict_find_body638.i:                              ; preds = %dict_find_body638.i, %dict_find_body638.i.preheader.new
  %dict_find_next65922952299.i = phi i32 [ 0, %dict_find_body638.i.preheader.new ], [ %dict_find_next659.i.1, %dict_find_body638.i ]
  %dict_find_next_result65722962298.i = phi i32 [ -1, %dict_find_body638.i.preheader.new ], [ %dict_find_next_result657.i.1, %dict_find_body638.i ]
  %niter31 = phi i32 [ 0, %dict_find_body638.i.preheader.new ], [ %niter31.next.1, %dict_find_body638.i ]
  %dict_find_not_found_yet644.i = icmp eq i32 %dict_find_next_result65722962298.i, -1
  %48 = sext i32 %dict_find_next65922952299.i to i64
  %dict_key_value_ptr647.i = getelementptr inbounds double, ptr %dict_key_values_base532.i, i64 %48
  %dict_key_value648.i = load double, ptr %dict_key_value_ptr647.i, align 8
  %dict_key_tag_ptr651.i = getelementptr inbounds i32, ptr %dict_key_tags_base535.i, i64 %48
  %dict_key_tag652.i = load i32, ptr %dict_key_tag_ptr651.i, align 4
  %value_tag_eq653.i = icmp eq i32 %dict_key_tag652.i, 0
  %value_eq654.i = fcmp oeq double %dict_key_value648.i, 2.000000e+00
  %runtime_eq655.i = and i1 %value_eq654.i, %value_tag_eq653.i
  %dict_find_should_store656.i = and i1 %dict_find_not_found_yet644.i, %runtime_eq655.i
  %dict_find_next_result657.i = select i1 %dict_find_should_store656.i, i32 %dict_find_next65922952299.i, i32 %dict_find_next_result65722962298.i
  %dict_find_next659.i = or disjoint i32 %dict_find_next65922952299.i, 1
  %dict_find_not_found_yet644.i.1 = icmp eq i32 %dict_find_next_result657.i, -1
  %49 = sext i32 %dict_find_next659.i to i64
  %dict_key_value_ptr647.i.1 = getelementptr inbounds double, ptr %dict_key_values_base532.i, i64 %49
  %dict_key_value648.i.1 = load double, ptr %dict_key_value_ptr647.i.1, align 8
  %dict_key_tag_ptr651.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base535.i, i64 %49
  %dict_key_tag652.i.1 = load i32, ptr %dict_key_tag_ptr651.i.1, align 4
  %value_tag_eq653.i.1 = icmp eq i32 %dict_key_tag652.i.1, 0
  %value_eq654.i.1 = fcmp oeq double %dict_key_value648.i.1, 2.000000e+00
  %runtime_eq655.i.1 = and i1 %value_eq654.i.1, %value_tag_eq653.i.1
  %dict_find_should_store656.i.1 = and i1 %dict_find_not_found_yet644.i.1, %runtime_eq655.i.1
  %dict_find_next_result657.i.1 = select i1 %dict_find_should_store656.i.1, i32 %dict_find_next659.i, i32 %dict_find_next_result657.i
  %dict_find_next659.i.1 = add nuw i32 %dict_find_next65922952299.i, 2
  %niter31.next.1 = add i32 %niter31, 2
  %niter31.ncmp.1.not = icmp eq i32 %niter31.next.1, %unroll_iter30
  br i1 %niter31.ncmp.1.not, label %dict_find_after639.i.loopexit.unr-lcssa, label %dict_find_body638.i

dict_find_after639.i.loopexit.unr-lcssa:          ; preds = %dict_find_body638.i, %dict_find_body638.i.preheader
  %dict_find_next_result657.i.lcssa.ph = phi i32 [ undef, %dict_find_body638.i.preheader ], [ %dict_find_next_result657.i.1, %dict_find_body638.i ]
  %dict_find_next65922952299.i.unr = phi i32 [ 0, %dict_find_body638.i.preheader ], [ %dict_find_next659.i.1, %dict_find_body638.i ]
  %dict_find_next_result65722962298.i.unr = phi i32 [ -1, %dict_find_body638.i.preheader ], [ %dict_find_next_result657.i.1, %dict_find_body638.i ]
  %lcmp.mod28.not = icmp eq i32 %xtraiter27, 0
  br i1 %lcmp.mod28.not, label %dict_find_after639.i, label %dict_find_body638.i.epil

dict_find_body638.i.epil:                         ; preds = %dict_find_after639.i.loopexit.unr-lcssa
  %dict_find_not_found_yet644.i.epil = icmp eq i32 %dict_find_next_result65722962298.i.unr, -1
  %50 = sext i32 %dict_find_next65922952299.i.unr to i64
  %dict_key_value_ptr647.i.epil = getelementptr inbounds double, ptr %dict_key_values_base532.i, i64 %50
  %dict_key_value648.i.epil = load double, ptr %dict_key_value_ptr647.i.epil, align 8
  %dict_key_tag_ptr651.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base535.i, i64 %50
  %dict_key_tag652.i.epil = load i32, ptr %dict_key_tag_ptr651.i.epil, align 4
  %value_tag_eq653.i.epil = icmp eq i32 %dict_key_tag652.i.epil, 0
  %value_eq654.i.epil = fcmp oeq double %dict_key_value648.i.epil, 2.000000e+00
  %runtime_eq655.i.epil = and i1 %value_eq654.i.epil, %value_tag_eq653.i.epil
  %dict_find_should_store656.i.epil = and i1 %dict_find_not_found_yet644.i.epil, %runtime_eq655.i.epil
  %dict_find_next_result657.i.epil = select i1 %dict_find_should_store656.i.epil, i32 %dict_find_next65922952299.i.unr, i32 %dict_find_next_result65722962298.i.unr
  br label %dict_find_after639.i

dict_find_after639.i:                             ; preds = %dict_find_body638.i.epil, %dict_find_after639.i.loopexit.unr-lcssa, %dict_find_after575.i
  %dict_find_next_result6572296.lcssa.i = phi i32 [ -1, %dict_find_after575.i ], [ %dict_find_next_result657.i.lcssa.ph, %dict_find_after639.i.loopexit.unr-lcssa ], [ %dict_find_next_result657.i.epil, %dict_find_body638.i.epil ]
  %51 = sext i32 %dict_find_next_result6572296.lcssa.i to i64
  %dict_value_ptr663.i = getelementptr inbounds double, ptr %dict_values_base538.i, i64 %51
  %dict_value667.i = load double, ptr %dict_value_ptr663.i, align 8
  %fadd.i = fadd double %dict_value603.i, %dict_value667.i
  br i1 %dict_find_keep_going5772290.not.i, label %dict_find_after724.i, label %dict_find_body723.i.preheader

dict_find_body723.i.preheader:                    ; preds = %dict_find_after639.i
  %52 = add i32 %dict_len482.i, %dict_len_inc543.i
  %xtraiter32 = and i32 %dict_next_len544.i, 1
  %53 = icmp eq i32 %52, 1
  br i1 %53, label %dict_find_after724.i.loopexit.unr-lcssa, label %dict_find_body723.i.preheader.new

dict_find_body723.i.preheader.new:                ; preds = %dict_find_body723.i.preheader
  %unroll_iter35 = and i32 %dict_next_len544.i, -2
  br label %dict_find_body723.i

dict_find_body723.i:                              ; preds = %dict_find_body723.i, %dict_find_body723.i.preheader.new
  %dict_find_next74423022306.i = phi i32 [ 0, %dict_find_body723.i.preheader.new ], [ %dict_find_next744.i.1, %dict_find_body723.i ]
  %dict_find_next_result74223032305.i = phi i32 [ -1, %dict_find_body723.i.preheader.new ], [ %dict_find_next_result742.i.1, %dict_find_body723.i ]
  %niter36 = phi i32 [ 0, %dict_find_body723.i.preheader.new ], [ %niter36.next.1, %dict_find_body723.i ]
  %dict_find_not_found_yet729.i = icmp eq i32 %dict_find_next_result74223032305.i, -1
  %54 = sext i32 %dict_find_next74423022306.i to i64
  %dict_key_value_ptr732.i = getelementptr inbounds double, ptr %dict_key_values_base532.i, i64 %54
  %dict_key_value733.i = load double, ptr %dict_key_value_ptr732.i, align 8
  %dict_key_tag_ptr736.i = getelementptr inbounds i32, ptr %dict_key_tags_base535.i, i64 %54
  %dict_key_tag737.i = load i32, ptr %dict_key_tag_ptr736.i, align 4
  %value_tag_eq738.i = icmp eq i32 %dict_key_tag737.i, 0
  %value_eq739.i = fcmp oeq double %dict_key_value733.i, 3.000000e+00
  %runtime_eq740.i = and i1 %value_eq739.i, %value_tag_eq738.i
  %dict_find_should_store741.i = and i1 %dict_find_not_found_yet729.i, %runtime_eq740.i
  %dict_find_next_result742.i = select i1 %dict_find_should_store741.i, i32 %dict_find_next74423022306.i, i32 %dict_find_next_result74223032305.i
  %dict_find_next744.i = or disjoint i32 %dict_find_next74423022306.i, 1
  %dict_find_not_found_yet729.i.1 = icmp eq i32 %dict_find_next_result742.i, -1
  %55 = sext i32 %dict_find_next744.i to i64
  %dict_key_value_ptr732.i.1 = getelementptr inbounds double, ptr %dict_key_values_base532.i, i64 %55
  %dict_key_value733.i.1 = load double, ptr %dict_key_value_ptr732.i.1, align 8
  %dict_key_tag_ptr736.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base535.i, i64 %55
  %dict_key_tag737.i.1 = load i32, ptr %dict_key_tag_ptr736.i.1, align 4
  %value_tag_eq738.i.1 = icmp eq i32 %dict_key_tag737.i.1, 0
  %value_eq739.i.1 = fcmp oeq double %dict_key_value733.i.1, 3.000000e+00
  %runtime_eq740.i.1 = and i1 %value_eq739.i.1, %value_tag_eq738.i.1
  %dict_find_should_store741.i.1 = and i1 %dict_find_not_found_yet729.i.1, %runtime_eq740.i.1
  %dict_find_next_result742.i.1 = select i1 %dict_find_should_store741.i.1, i32 %dict_find_next744.i, i32 %dict_find_next_result742.i
  %dict_find_next744.i.1 = add nuw i32 %dict_find_next74423022306.i, 2
  %niter36.next.1 = add i32 %niter36, 2
  %niter36.ncmp.1.not = icmp eq i32 %niter36.next.1, %unroll_iter35
  br i1 %niter36.ncmp.1.not, label %dict_find_after724.i.loopexit.unr-lcssa, label %dict_find_body723.i

dict_find_after724.i.loopexit.unr-lcssa:          ; preds = %dict_find_body723.i, %dict_find_body723.i.preheader
  %dict_find_next_result742.i.lcssa.ph = phi i32 [ undef, %dict_find_body723.i.preheader ], [ %dict_find_next_result742.i.1, %dict_find_body723.i ]
  %dict_find_next74423022306.i.unr = phi i32 [ 0, %dict_find_body723.i.preheader ], [ %dict_find_next744.i.1, %dict_find_body723.i ]
  %dict_find_next_result74223032305.i.unr = phi i32 [ -1, %dict_find_body723.i.preheader ], [ %dict_find_next_result742.i.1, %dict_find_body723.i ]
  %lcmp.mod33.not = icmp eq i32 %xtraiter32, 0
  br i1 %lcmp.mod33.not, label %dict_find_after724.i, label %dict_find_body723.i.epil

dict_find_body723.i.epil:                         ; preds = %dict_find_after724.i.loopexit.unr-lcssa
  %dict_find_not_found_yet729.i.epil = icmp eq i32 %dict_find_next_result74223032305.i.unr, -1
  %56 = sext i32 %dict_find_next74423022306.i.unr to i64
  %dict_key_value_ptr732.i.epil = getelementptr inbounds double, ptr %dict_key_values_base532.i, i64 %56
  %dict_key_value733.i.epil = load double, ptr %dict_key_value_ptr732.i.epil, align 8
  %dict_key_tag_ptr736.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base535.i, i64 %56
  %dict_key_tag737.i.epil = load i32, ptr %dict_key_tag_ptr736.i.epil, align 4
  %value_tag_eq738.i.epil = icmp eq i32 %dict_key_tag737.i.epil, 0
  %value_eq739.i.epil = fcmp oeq double %dict_key_value733.i.epil, 3.000000e+00
  %runtime_eq740.i.epil = and i1 %value_eq739.i.epil, %value_tag_eq738.i.epil
  %dict_find_should_store741.i.epil = and i1 %dict_find_not_found_yet729.i.epil, %runtime_eq740.i.epil
  %dict_find_next_result742.i.epil = select i1 %dict_find_should_store741.i.epil, i32 %dict_find_next74423022306.i.unr, i32 %dict_find_next_result74223032305.i.unr
  br label %dict_find_after724.i

dict_find_after724.i:                             ; preds = %dict_find_body723.i.epil, %dict_find_after724.i.loopexit.unr-lcssa, %dict_find_after639.i
  %dict_find_next_result7422303.lcssa.i = phi i32 [ -1, %dict_find_after639.i ], [ %dict_find_next_result742.i.lcssa.ph, %dict_find_after724.i.loopexit.unr-lcssa ], [ %dict_find_next_result742.i.epil, %dict_find_body723.i.epil ]
  %dict_not_found746.i = icmp eq i32 %dict_find_next_result7422303.lcssa.i, -1
  %dict_capacity748.i = load i32, ptr %dict_capacity_ptr.i, align 4
  %dict_needs_growth749.not.i = icmp ult i32 %dict_next_len544.i, %dict_capacity748.i
  br i1 %dict_needs_growth749.not.i, label %dict_grow_after751.i, label %dict_grow750.i

dict_grow750.i:                                   ; preds = %dict_find_after724.i
  %dict_capacity_doubled752.i = shl i32 %dict_capacity748.i, 1
  %dict_value_bytes753.i = shl i32 %dict_capacity748.i, 4
  %dict_tag_bytes754.i = shl i32 %dict_capacity748.i, 3
  %dict_key_values760.i = tail call ptr @realloc(ptr %dict_key_values_base532.i, i32 %dict_value_bytes753.i)
  store ptr %dict_key_values760.i, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags761.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tags762.i = tail call ptr @realloc(ptr %dict_key_tags761.i, i32 %dict_tag_bytes754.i)
  store ptr %dict_key_tags762.i, ptr %dict_key_tags_slot.i, align 8
  %dict_values763.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_values764.i = tail call ptr @realloc(ptr %dict_values763.i, i32 %dict_value_bytes753.i)
  store ptr %dict_values764.i, ptr %dict_values_slot.i, align 8
  %dict_value_tags765.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tags766.i = tail call ptr @realloc(ptr %dict_value_tags765.i, i32 %dict_tag_bytes754.i)
  store ptr %dict_value_tags766.i, ptr %dict_value_tags_slot.i, align 8
  store i32 %dict_capacity_doubled752.i, ptr %dict_capacity_ptr.i, align 4
  br label %dict_grow_after751.i

dict_grow_after751.i:                             ; preds = %dict_grow750.i, %dict_find_after724.i
  %dict_store_index767.i = select i1 %dict_not_found746.i, i32 %dict_next_len544.i, i32 %dict_find_next_result7422303.lcssa.i
  %dict_key_values_base769.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %57 = sext i32 %dict_store_index767.i to i64
  %dict_key_value_ptr770.i = getelementptr inbounds double, ptr %dict_key_values_base769.i, i64 %57
  store double 3.000000e+00, ptr %dict_key_value_ptr770.i, align 8
  %dict_key_tags_base772.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %dict_key_tag_ptr773.i = getelementptr inbounds i32, ptr %dict_key_tags_base772.i, i64 %57
  store i32 0, ptr %dict_key_tag_ptr773.i, align 4
  %dict_values_base775.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_ptr776.i = getelementptr inbounds double, ptr %dict_values_base775.i, i64 %57
  store double %fadd.i, ptr %dict_value_ptr776.i, align 8
  %dict_value_tags_base778.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr779.i = getelementptr inbounds i32, ptr %dict_value_tags_base778.i, i64 %57
  store i32 0, ptr %dict_value_tag_ptr779.i, align 4
  %dict_len_inc780.i = zext i1 %dict_not_found746.i to i32
  %dict_next_len781.i = add i32 %dict_next_len544.i, %dict_len_inc780.i
  store i32 %dict_next_len781.i, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going8142311.not.i = icmp eq i32 %dict_next_len781.i, 0
  br i1 %dict_find_keep_going8142311.not.i, label %dict_find_after812.i, label %dict_find_body811.i.preheader

dict_find_body811.i.preheader:                    ; preds = %dict_grow_after751.i
  %58 = add i32 %dict_len482.i, %dict_len_inc543.i
  %59 = add i32 %58, %dict_len_inc780.i
  %xtraiter37 = and i32 %dict_next_len781.i, 1
  %60 = icmp eq i32 %59, 1
  br i1 %60, label %dict_find_after812.i.loopexit.unr-lcssa, label %dict_find_body811.i.preheader.new

dict_find_body811.i.preheader.new:                ; preds = %dict_find_body811.i.preheader
  %unroll_iter40 = and i32 %dict_next_len781.i, -2
  br label %dict_find_body811.i

dict_find_body811.i:                              ; preds = %dict_find_body811.i, %dict_find_body811.i.preheader.new
  %dict_find_next83223092313.i = phi i32 [ 0, %dict_find_body811.i.preheader.new ], [ %dict_find_next832.i.1, %dict_find_body811.i ]
  %dict_find_next_result83023102312.i = phi i32 [ -1, %dict_find_body811.i.preheader.new ], [ %dict_find_next_result830.i.1, %dict_find_body811.i ]
  %niter41 = phi i32 [ 0, %dict_find_body811.i.preheader.new ], [ %niter41.next.1, %dict_find_body811.i ]
  %dict_find_not_found_yet817.i = icmp eq i32 %dict_find_next_result83023102312.i, -1
  %61 = sext i32 %dict_find_next83223092313.i to i64
  %dict_key_value_ptr820.i = getelementptr inbounds double, ptr %dict_key_values_base769.i, i64 %61
  %dict_key_value821.i = load double, ptr %dict_key_value_ptr820.i, align 8
  %dict_key_tag_ptr824.i = getelementptr inbounds i32, ptr %dict_key_tags_base772.i, i64 %61
  %dict_key_tag825.i = load i32, ptr %dict_key_tag_ptr824.i, align 4
  %value_tag_eq826.i = icmp eq i32 %dict_key_tag825.i, 0
  %value_eq827.i = fcmp oeq double %dict_key_value821.i, 2.000000e+00
  %runtime_eq828.i = and i1 %value_eq827.i, %value_tag_eq826.i
  %dict_find_should_store829.i = and i1 %dict_find_not_found_yet817.i, %runtime_eq828.i
  %dict_find_next_result830.i = select i1 %dict_find_should_store829.i, i32 %dict_find_next83223092313.i, i32 %dict_find_next_result83023102312.i
  %dict_find_next832.i = or disjoint i32 %dict_find_next83223092313.i, 1
  %dict_find_not_found_yet817.i.1 = icmp eq i32 %dict_find_next_result830.i, -1
  %62 = sext i32 %dict_find_next832.i to i64
  %dict_key_value_ptr820.i.1 = getelementptr inbounds double, ptr %dict_key_values_base769.i, i64 %62
  %dict_key_value821.i.1 = load double, ptr %dict_key_value_ptr820.i.1, align 8
  %dict_key_tag_ptr824.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base772.i, i64 %62
  %dict_key_tag825.i.1 = load i32, ptr %dict_key_tag_ptr824.i.1, align 4
  %value_tag_eq826.i.1 = icmp eq i32 %dict_key_tag825.i.1, 0
  %value_eq827.i.1 = fcmp oeq double %dict_key_value821.i.1, 2.000000e+00
  %runtime_eq828.i.1 = and i1 %value_eq827.i.1, %value_tag_eq826.i.1
  %dict_find_should_store829.i.1 = and i1 %dict_find_not_found_yet817.i.1, %runtime_eq828.i.1
  %dict_find_next_result830.i.1 = select i1 %dict_find_should_store829.i.1, i32 %dict_find_next832.i, i32 %dict_find_next_result830.i
  %dict_find_next832.i.1 = add nuw i32 %dict_find_next83223092313.i, 2
  %niter41.next.1 = add i32 %niter41, 2
  %niter41.ncmp.1.not = icmp eq i32 %niter41.next.1, %unroll_iter40
  br i1 %niter41.ncmp.1.not, label %dict_find_after812.i.loopexit.unr-lcssa, label %dict_find_body811.i

dict_find_after812.i.loopexit.unr-lcssa:          ; preds = %dict_find_body811.i, %dict_find_body811.i.preheader
  %dict_find_next_result830.i.lcssa.ph = phi i32 [ undef, %dict_find_body811.i.preheader ], [ %dict_find_next_result830.i.1, %dict_find_body811.i ]
  %dict_find_next83223092313.i.unr = phi i32 [ 0, %dict_find_body811.i.preheader ], [ %dict_find_next832.i.1, %dict_find_body811.i ]
  %dict_find_next_result83023102312.i.unr = phi i32 [ -1, %dict_find_body811.i.preheader ], [ %dict_find_next_result830.i.1, %dict_find_body811.i ]
  %lcmp.mod38.not = icmp eq i32 %xtraiter37, 0
  br i1 %lcmp.mod38.not, label %dict_find_after812.i, label %dict_find_body811.i.epil

dict_find_body811.i.epil:                         ; preds = %dict_find_after812.i.loopexit.unr-lcssa
  %dict_find_not_found_yet817.i.epil = icmp eq i32 %dict_find_next_result83023102312.i.unr, -1
  %63 = sext i32 %dict_find_next83223092313.i.unr to i64
  %dict_key_value_ptr820.i.epil = getelementptr inbounds double, ptr %dict_key_values_base769.i, i64 %63
  %dict_key_value821.i.epil = load double, ptr %dict_key_value_ptr820.i.epil, align 8
  %dict_key_tag_ptr824.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base772.i, i64 %63
  %dict_key_tag825.i.epil = load i32, ptr %dict_key_tag_ptr824.i.epil, align 4
  %value_tag_eq826.i.epil = icmp eq i32 %dict_key_tag825.i.epil, 0
  %value_eq827.i.epil = fcmp oeq double %dict_key_value821.i.epil, 2.000000e+00
  %runtime_eq828.i.epil = and i1 %value_eq827.i.epil, %value_tag_eq826.i.epil
  %dict_find_should_store829.i.epil = and i1 %dict_find_not_found_yet817.i.epil, %runtime_eq828.i.epil
  %dict_find_next_result830.i.epil = select i1 %dict_find_should_store829.i.epil, i32 %dict_find_next83223092313.i.unr, i32 %dict_find_next_result83023102312.i.unr
  br label %dict_find_after812.i

dict_find_after812.i:                             ; preds = %dict_find_body811.i.epil, %dict_find_after812.i.loopexit.unr-lcssa, %dict_grow_after751.i
  %dict_find_next_result8302310.lcssa.i = phi i32 [ -1, %dict_grow_after751.i ], [ %dict_find_next_result830.i.lcssa.ph, %dict_find_after812.i.loopexit.unr-lcssa ], [ %dict_find_next_result830.i.epil, %dict_find_body811.i.epil ]
  %64 = sext i32 %dict_find_next_result8302310.lcssa.i to i64
  %dict_value_ptr836.i = getelementptr inbounds double, ptr %dict_values_base775.i, i64 %64
  %dict_value_tag_ptr839.i = getelementptr inbounds i32, ptr %dict_value_tags_base778.i, i64 %64
  %dict_value840.i = load double, ptr %dict_value_ptr836.i, align 8
  %dict_value_tag841.i = load i32, ptr %dict_value_tag_ptr839.i, align 4
  switch i32 %dict_value_tag841.i, label %print_number856.i [
    i32 1, label %print_bool852.i
    i32 5, label %print_list854.i
    i32 6, label %print_dict855.i
    i32 4, label %print_string853.i
  ]

print_bool852.i:                                  ; preds = %dict_find_after812.i
  %bool_true865.i = fcmp ueq double %dict_value840.i, 0.000000e+00
  br i1 %bool_true865.i, label %print_false867.i, label %print_true866.i

print_string853.i:                                ; preds = %dict_find_after812.i
  %string_id870.i = fptoui double %dict_value840.i to i32
  switch i32 %string_id870.i, label %print_after857.i [
    i32 0, label %print_string_0872.i
    i32 1, label %print_string_1873.i
  ]

print_list854.i:                                  ; preds = %dict_find_after812.i
  %putchar2206.i = tail call i32 @putchar(i32 91)
  %list_len_id877.i = fptoui double %dict_value840.i to i32
  %65 = sext i32 %list_len_id877.i to i64
  %list_length_ptr878.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %65
  %list_len879.i = load i32, ptr %list_length_ptr878.i, align 4
  %print_list_keep_going8852318.not.i = icmp eq i32 %list_len879.i, 0
  br i1 %print_list_keep_going8852318.not.i, label %print_list_after883.i, label %print_list_body882.lr.ph.i

print_list_body882.lr.ph.i:                       ; preds = %print_list854.i
  %list_value_base_slot892.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %65
  %list_value_base893.peel.i = load ptr, ptr %list_value_base_slot892.i, align 8
  %list_value898.peel.i = load double, ptr %list_value_base893.peel.i, align 8
  %print_inline_number_call900.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value898.peel.i)
  %print_list_keep_going885.peel.not.i = icmp eq i32 %list_len879.i, 1
  br i1 %print_list_keep_going885.peel.not.i, label %print_list_after883.i, label %print_list_body882.i

print_dict855.i:                                  ; preds = %dict_find_after812.i
  %putchar2203.i = tail call i32 @putchar(i32 123)
  %dict_len_id905.i = fptoui double %dict_value840.i to i32
  %66 = sext i32 %dict_len_id905.i to i64
  %dict_length_ptr906.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %66
  %dict_len907.i = load i32, ptr %dict_length_ptr906.i, align 4
  %print_dict_keep_going9142316.not.i = icmp eq i32 %dict_len907.i, 0
  br i1 %print_dict_keep_going9142316.not.i, label %print_dict_after912.i, label %print_dict_body911.lr.ph.i

print_dict_body911.lr.ph.i:                       ; preds = %print_dict855.i
  %dict_key_values_slot920.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %66
  %dict_values_slot928.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %66
  %dict_key_values_base921.peel.i = load ptr, ptr %dict_key_values_slot920.i, align 8
  %print_dict_key923.peel.i = load double, ptr %dict_key_values_base921.peel.i, align 8
  %dict_values_base929.peel.i = load ptr, ptr %dict_values_slot928.i, align 8
  %print_dict_value931.peel.i = load double, ptr %dict_values_base929.peel.i, align 8
  %print_inline_number_call936.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key923.peel.i)
  %print_dict_colon937.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call938.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value931.peel.i)
  %print_dict_keep_going914.peel.not.i = icmp eq i32 %dict_len907.i, 1
  br i1 %print_dict_keep_going914.peel.not.i, label %print_dict_after912.i, label %print_dict_body911.i

print_number856.i:                                ; preds = %dict_find_after812.i
  %print_number_call942.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value840.i)
  br label %print_after857.i

print_after857.i:                                 ; preds = %print_dict_after912.i, %print_list_after883.i, %print_string_1873.i, %print_string_0872.i, %print_false867.i, %print_true866.i, %print_number856.i, %print_string853.i
  %dict_len978.i = load i32, ptr %dict_length_ptr.i, align 4
  %dict_find_keep_going9852322.not.i = icmp eq i32 %dict_len978.i, 0
  br i1 %dict_find_keep_going9852322.not.i, label %dict_find_after983.i, label %dict_find_body982.lr.ph.i

dict_find_body982.lr.ph.i:                        ; preds = %print_after857.i
  %dict_key_values_base990.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %dict_key_tags_base994.i = load ptr, ptr %dict_key_tags_slot.i, align 8
  %xtraiter42 = and i32 %dict_len978.i, 1
  %67 = icmp eq i32 %dict_len978.i, 1
  br i1 %67, label %dict_find_after983.i.loopexit.unr-lcssa, label %dict_find_body982.lr.ph.i.new

dict_find_body982.lr.ph.i.new:                    ; preds = %dict_find_body982.lr.ph.i
  %unroll_iter45 = and i32 %dict_len978.i, -2
  br label %dict_find_body982.i

print_true866.i:                                  ; preds = %print_bool852.i
  %puts2210.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %print_after857.i

print_false867.i:                                 ; preds = %print_bool852.i
  %puts2209.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %print_after857.i

print_string_0872.i:                              ; preds = %print_string853.i
  %puts2202.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %print_after857.i

print_string_1873.i:                              ; preds = %print_string853.i
  %puts2201.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %print_after857.i

print_list_body882.i:                             ; preds = %print_list_body882.lr.ph.i, %print_list_body882.i
  %storemerge22072319.i = phi i32 [ %print_list_next902.i, %print_list_body882.i ], [ 1, %print_list_body882.lr.ph.i ]
  %print_list_comma_call890.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %list_value_base893.i = load ptr, ptr %list_value_base_slot892.i, align 8
  %68 = sext i32 %storemerge22072319.i to i64
  %list_value_ptr894.i = getelementptr inbounds double, ptr %list_value_base893.i, i64 %68
  %list_value898.i = load double, ptr %list_value_ptr894.i, align 8
  %print_inline_number_call900.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value898.i)
  %print_list_next902.i = add nuw i32 %storemerge22072319.i, 1
  %print_list_keep_going885.i = icmp ult i32 %print_list_next902.i, %list_len879.i
  br i1 %print_list_keep_going885.i, label %print_list_body882.i, label %print_list_after883.i, !llvm.loop !5

print_list_after883.i:                            ; preds = %print_list_body882.i, %print_list_body882.lr.ph.i, %print_list854.i
  %puts2208.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %print_after857.i

print_dict_body911.i:                             ; preds = %print_dict_body911.lr.ph.i, %print_dict_body911.i
  %storemerge22042317.i = phi i32 [ %print_dict_next940.i, %print_dict_body911.i ], [ 1, %print_dict_body911.lr.ph.i ]
  %print_dict_comma_call919.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_values_base921.i = load ptr, ptr %dict_key_values_slot920.i, align 8
  %69 = sext i32 %storemerge22042317.i to i64
  %dict_key_value_ptr922.i = getelementptr inbounds double, ptr %dict_key_values_base921.i, i64 %69
  %print_dict_key923.i = load double, ptr %dict_key_value_ptr922.i, align 8
  %dict_values_base929.i = load ptr, ptr %dict_values_slot928.i, align 8
  %dict_value_ptr930.i = getelementptr inbounds double, ptr %dict_values_base929.i, i64 %69
  %print_dict_value931.i = load double, ptr %dict_value_ptr930.i, align 8
  %print_inline_number_call936.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key923.i)
  %print_dict_colon937.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call938.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value931.i)
  %print_dict_next940.i = add nuw i32 %storemerge22042317.i, 1
  %print_dict_keep_going914.i = icmp ult i32 %print_dict_next940.i, %dict_len907.i
  br i1 %print_dict_keep_going914.i, label %print_dict_body911.i, label %print_dict_after912.i, !llvm.loop !6

print_dict_after912.i:                            ; preds = %print_dict_body911.i, %print_dict_body911.lr.ph.i, %print_dict855.i
  %puts2205.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %print_after857.i

dict_find_body982.i:                              ; preds = %dict_find_body982.i, %dict_find_body982.lr.ph.i.new
  %dict_find_next100323202324.i = phi i32 [ 0, %dict_find_body982.lr.ph.i.new ], [ %dict_find_next1003.i.1, %dict_find_body982.i ]
  %dict_find_next_result100123212323.i = phi i32 [ -1, %dict_find_body982.lr.ph.i.new ], [ %dict_find_next_result1001.i.1, %dict_find_body982.i ]
  %niter46 = phi i32 [ 0, %dict_find_body982.lr.ph.i.new ], [ %niter46.next.1, %dict_find_body982.i ]
  %dict_find_not_found_yet988.i = icmp eq i32 %dict_find_next_result100123212323.i, -1
  %70 = sext i32 %dict_find_next100323202324.i to i64
  %dict_key_value_ptr991.i = getelementptr inbounds double, ptr %dict_key_values_base990.i, i64 %70
  %dict_key_value992.i = load double, ptr %dict_key_value_ptr991.i, align 8
  %dict_key_tag_ptr995.i = getelementptr inbounds i32, ptr %dict_key_tags_base994.i, i64 %70
  %dict_key_tag996.i = load i32, ptr %dict_key_tag_ptr995.i, align 4
  %value_tag_eq997.i = icmp eq i32 %dict_key_tag996.i, 0
  %value_eq998.i = fcmp oeq double %dict_key_value992.i, 3.000000e+00
  %runtime_eq999.i = and i1 %value_eq998.i, %value_tag_eq997.i
  %dict_find_should_store1000.i = and i1 %dict_find_not_found_yet988.i, %runtime_eq999.i
  %dict_find_next_result1001.i = select i1 %dict_find_should_store1000.i, i32 %dict_find_next100323202324.i, i32 %dict_find_next_result100123212323.i
  %dict_find_next1003.i = or disjoint i32 %dict_find_next100323202324.i, 1
  %dict_find_not_found_yet988.i.1 = icmp eq i32 %dict_find_next_result1001.i, -1
  %71 = sext i32 %dict_find_next1003.i to i64
  %dict_key_value_ptr991.i.1 = getelementptr inbounds double, ptr %dict_key_values_base990.i, i64 %71
  %dict_key_value992.i.1 = load double, ptr %dict_key_value_ptr991.i.1, align 8
  %dict_key_tag_ptr995.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base994.i, i64 %71
  %dict_key_tag996.i.1 = load i32, ptr %dict_key_tag_ptr995.i.1, align 4
  %value_tag_eq997.i.1 = icmp eq i32 %dict_key_tag996.i.1, 0
  %value_eq998.i.1 = fcmp oeq double %dict_key_value992.i.1, 3.000000e+00
  %runtime_eq999.i.1 = and i1 %value_eq998.i.1, %value_tag_eq997.i.1
  %dict_find_should_store1000.i.1 = and i1 %dict_find_not_found_yet988.i.1, %runtime_eq999.i.1
  %dict_find_next_result1001.i.1 = select i1 %dict_find_should_store1000.i.1, i32 %dict_find_next1003.i, i32 %dict_find_next_result1001.i
  %dict_find_next1003.i.1 = add nuw i32 %dict_find_next100323202324.i, 2
  %niter46.next.1 = add i32 %niter46, 2
  %niter46.ncmp.1.not = icmp eq i32 %niter46.next.1, %unroll_iter45
  br i1 %niter46.ncmp.1.not, label %dict_find_after983.i.loopexit.unr-lcssa, label %dict_find_body982.i

dict_find_after983.i.loopexit.unr-lcssa:          ; preds = %dict_find_body982.i, %dict_find_body982.lr.ph.i
  %dict_find_next_result1001.i.lcssa.ph = phi i32 [ undef, %dict_find_body982.lr.ph.i ], [ %dict_find_next_result1001.i.1, %dict_find_body982.i ]
  %dict_find_next100323202324.i.unr = phi i32 [ 0, %dict_find_body982.lr.ph.i ], [ %dict_find_next1003.i.1, %dict_find_body982.i ]
  %dict_find_next_result100123212323.i.unr = phi i32 [ -1, %dict_find_body982.lr.ph.i ], [ %dict_find_next_result1001.i.1, %dict_find_body982.i ]
  %lcmp.mod43.not = icmp eq i32 %xtraiter42, 0
  br i1 %lcmp.mod43.not, label %dict_find_after983.i, label %dict_find_body982.i.epil

dict_find_body982.i.epil:                         ; preds = %dict_find_after983.i.loopexit.unr-lcssa
  %dict_find_not_found_yet988.i.epil = icmp eq i32 %dict_find_next_result100123212323.i.unr, -1
  %72 = sext i32 %dict_find_next100323202324.i.unr to i64
  %dict_key_value_ptr991.i.epil = getelementptr inbounds double, ptr %dict_key_values_base990.i, i64 %72
  %dict_key_value992.i.epil = load double, ptr %dict_key_value_ptr991.i.epil, align 8
  %dict_key_tag_ptr995.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base994.i, i64 %72
  %dict_key_tag996.i.epil = load i32, ptr %dict_key_tag_ptr995.i.epil, align 4
  %value_tag_eq997.i.epil = icmp eq i32 %dict_key_tag996.i.epil, 0
  %value_eq998.i.epil = fcmp oeq double %dict_key_value992.i.epil, 3.000000e+00
  %runtime_eq999.i.epil = and i1 %value_eq998.i.epil, %value_tag_eq997.i.epil
  %dict_find_should_store1000.i.epil = and i1 %dict_find_not_found_yet988.i.epil, %runtime_eq999.i.epil
  %dict_find_next_result1001.i.epil = select i1 %dict_find_should_store1000.i.epil, i32 %dict_find_next100323202324.i.unr, i32 %dict_find_next_result100123212323.i.unr
  br label %dict_find_after983.i

dict_find_after983.i:                             ; preds = %dict_find_body982.i.epil, %dict_find_after983.i.loopexit.unr-lcssa, %print_after857.i
  %dict_find_next_result10012321.lcssa.i = phi i32 [ -1, %print_after857.i ], [ %dict_find_next_result1001.i.lcssa.ph, %dict_find_after983.i.loopexit.unr-lcssa ], [ %dict_find_next_result1001.i.epil, %dict_find_body982.i.epil ]
  %dict_values_base1006.i = load ptr, ptr %dict_values_slot.i, align 8
  %73 = sext i32 %dict_find_next_result10012321.lcssa.i to i64
  %dict_value_ptr1007.i = getelementptr inbounds double, ptr %dict_values_base1006.i, i64 %73
  %dict_value_tags_base1009.i = load ptr, ptr %dict_value_tags_slot.i, align 8
  %dict_value_tag_ptr1010.i = getelementptr inbounds i32, ptr %dict_value_tags_base1009.i, i64 %73
  %dict_value1011.i = load double, ptr %dict_value_ptr1007.i, align 8
  %dict_value_tag1012.i = load i32, ptr %dict_value_tag_ptr1010.i, align 4
  switch i32 %dict_value_tag1012.i, label %print_number1027.i [
    i32 1, label %print_bool1023.i
    i32 5, label %print_list1025.i
    i32 6, label %print_dict1026.i
    i32 4, label %print_string1024.i
  ]

print_bool1023.i:                                 ; preds = %dict_find_after983.i
  %bool_true1036.i = fcmp ueq double %dict_value1011.i, 0.000000e+00
  br i1 %bool_true1036.i, label %print_false1038.i, label %print_true1037.i

print_string1024.i:                               ; preds = %dict_find_after983.i
  %string_id1041.i = fptoui double %dict_value1011.i to i32
  switch i32 %string_id1041.i, label %print_after1028.i [
    i32 0, label %print_string_01043.i
    i32 1, label %print_string_11044.i
  ]

print_list1025.i:                                 ; preds = %dict_find_after983.i
  %putchar2216.i = tail call i32 @putchar(i32 91)
  %list_len_id1048.i = fptoui double %dict_value1011.i to i32
  %74 = sext i32 %list_len_id1048.i to i64
  %list_length_ptr1049.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %74
  %list_len1050.i = load i32, ptr %list_length_ptr1049.i, align 4
  %print_list_keep_going10562329.not.i = icmp eq i32 %list_len1050.i, 0
  br i1 %print_list_keep_going10562329.not.i, label %print_list_after1054.i, label %print_list_body1053.lr.ph.i

print_list_body1053.lr.ph.i:                      ; preds = %print_list1025.i
  %list_value_base_slot1063.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %74
  %list_value_base1064.peel.i = load ptr, ptr %list_value_base_slot1063.i, align 8
  %list_value1069.peel.i = load double, ptr %list_value_base1064.peel.i, align 8
  %print_inline_number_call1071.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value1069.peel.i)
  %print_list_keep_going1056.peel.not.i = icmp eq i32 %list_len1050.i, 1
  br i1 %print_list_keep_going1056.peel.not.i, label %print_list_after1054.i, label %print_list_body1053.i

print_dict1026.i:                                 ; preds = %dict_find_after983.i
  %putchar2213.i = tail call i32 @putchar(i32 123)
  %dict_len_id1076.i = fptoui double %dict_value1011.i to i32
  %75 = sext i32 %dict_len_id1076.i to i64
  %dict_length_ptr1077.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %75
  %dict_len1078.i = load i32, ptr %dict_length_ptr1077.i, align 4
  %print_dict_keep_going10852327.not.i = icmp eq i32 %dict_len1078.i, 0
  br i1 %print_dict_keep_going10852327.not.i, label %print_dict_after1083.i, label %print_dict_body1082.lr.ph.i

print_dict_body1082.lr.ph.i:                      ; preds = %print_dict1026.i
  %dict_key_values_slot1091.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %75
  %dict_values_slot1099.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %75
  %dict_key_values_base1092.peel.i = load ptr, ptr %dict_key_values_slot1091.i, align 8
  %print_dict_key1094.peel.i = load double, ptr %dict_key_values_base1092.peel.i, align 8
  %dict_values_base1100.peel.i = load ptr, ptr %dict_values_slot1099.i, align 8
  %print_dict_value1102.peel.i = load double, ptr %dict_values_base1100.peel.i, align 8
  %print_inline_number_call1107.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1094.peel.i)
  %print_dict_colon1108.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1109.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1102.peel.i)
  %print_dict_keep_going1085.peel.not.i = icmp eq i32 %dict_len1078.i, 1
  br i1 %print_dict_keep_going1085.peel.not.i, label %print_dict_after1083.i, label %print_dict_body1082.i

print_number1027.i:                               ; preds = %dict_find_after983.i
  %print_number_call1113.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value1011.i)
  br label %print_after1028.i

print_after1028.i:                                ; preds = %print_dict_after1083.i, %print_list_after1054.i, %print_string_11044.i, %print_string_01043.i, %print_false1038.i, %print_true1037.i, %print_number1027.i, %print_string1024.i
  %dict_len1138.i = load i32, ptr %dict_length_ptr.i, align 4
  %len_f64.i = uitofp i32 %dict_len1138.i to double
  %print_number_call1239.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %len_f64.i)
  %putchar2221.i = tail call i32 @putchar(i32 123)
  %dict_len1317.i = load i32, ptr %dict_length_ptr.i, align 4
  %print_dict_keep_going13242331.not.i = icmp eq i32 %dict_len1317.i, 0
  br i1 %print_dict_keep_going13242331.not.i, label %print_dict_after1322.i, label %print_dict_body1321.lr.ph.i

print_dict_body1321.lr.ph.i:                      ; preds = %print_after1028.i
  %dict_key_values_base1331.peel.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %print_dict_key1333.peel.i = load double, ptr %dict_key_values_base1331.peel.i, align 8
  %dict_values_base1339.peel.i = load ptr, ptr %dict_values_slot.i, align 8
  %print_dict_value1341.peel.i = load double, ptr %dict_values_base1339.peel.i, align 8
  %print_inline_number_call1346.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1333.peel.i)
  %print_dict_colon1347.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1348.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1341.peel.i)
  %print_dict_keep_going1324.peel.not.i = icmp eq i32 %dict_len1317.i, 1
  br i1 %print_dict_keep_going1324.peel.not.i, label %print_dict_after1322.i, label %print_dict_body1321.i

print_true1037.i:                                 ; preds = %print_bool1023.i
  %puts2220.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %print_after1028.i

print_false1038.i:                                ; preds = %print_bool1023.i
  %puts2219.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %print_after1028.i

print_string_01043.i:                             ; preds = %print_string1024.i
  %puts2212.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %print_after1028.i

print_string_11044.i:                             ; preds = %print_string1024.i
  %puts2211.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %print_after1028.i

print_list_body1053.i:                            ; preds = %print_list_body1053.lr.ph.i, %print_list_body1053.i
  %storemerge22172330.i = phi i32 [ %print_list_next1073.i, %print_list_body1053.i ], [ 1, %print_list_body1053.lr.ph.i ]
  %print_list_comma_call1061.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %list_value_base1064.i = load ptr, ptr %list_value_base_slot1063.i, align 8
  %76 = sext i32 %storemerge22172330.i to i64
  %list_value_ptr1065.i = getelementptr inbounds double, ptr %list_value_base1064.i, i64 %76
  %list_value1069.i = load double, ptr %list_value_ptr1065.i, align 8
  %print_inline_number_call1071.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value1069.i)
  %print_list_next1073.i = add nuw i32 %storemerge22172330.i, 1
  %print_list_keep_going1056.i = icmp ult i32 %print_list_next1073.i, %list_len1050.i
  br i1 %print_list_keep_going1056.i, label %print_list_body1053.i, label %print_list_after1054.i, !llvm.loop !7

print_list_after1054.i:                           ; preds = %print_list_body1053.i, %print_list_body1053.lr.ph.i, %print_list1025.i
  %puts2218.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %print_after1028.i

print_dict_body1082.i:                            ; preds = %print_dict_body1082.lr.ph.i, %print_dict_body1082.i
  %storemerge22142328.i = phi i32 [ %print_dict_next1111.i, %print_dict_body1082.i ], [ 1, %print_dict_body1082.lr.ph.i ]
  %print_dict_comma_call1090.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_values_base1092.i = load ptr, ptr %dict_key_values_slot1091.i, align 8
  %77 = sext i32 %storemerge22142328.i to i64
  %dict_key_value_ptr1093.i = getelementptr inbounds double, ptr %dict_key_values_base1092.i, i64 %77
  %print_dict_key1094.i = load double, ptr %dict_key_value_ptr1093.i, align 8
  %dict_values_base1100.i = load ptr, ptr %dict_values_slot1099.i, align 8
  %dict_value_ptr1101.i = getelementptr inbounds double, ptr %dict_values_base1100.i, i64 %77
  %print_dict_value1102.i = load double, ptr %dict_value_ptr1101.i, align 8
  %print_inline_number_call1107.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1094.i)
  %print_dict_colon1108.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1109.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1102.i)
  %print_dict_next1111.i = add nuw i32 %storemerge22142328.i, 1
  %print_dict_keep_going1085.i = icmp ult i32 %print_dict_next1111.i, %dict_len1078.i
  br i1 %print_dict_keep_going1085.i, label %print_dict_body1082.i, label %print_dict_after1083.i, !llvm.loop !8

print_dict_after1083.i:                           ; preds = %print_dict_body1082.i, %print_dict_body1082.lr.ph.i, %print_dict1026.i
  %puts2215.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %print_after1028.i

print_dict_body1321.i:                            ; preds = %print_dict_body1321.lr.ph.i, %print_dict_body1321.i
  %storemerge22222332.i = phi i32 [ %print_dict_next1350.i, %print_dict_body1321.i ], [ 1, %print_dict_body1321.lr.ph.i ]
  %print_dict_comma_call1329.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_values_base1331.i = load ptr, ptr %dict_key_values_slot.i, align 8
  %78 = sext i32 %storemerge22222332.i to i64
  %dict_key_value_ptr1332.i = getelementptr inbounds double, ptr %dict_key_values_base1331.i, i64 %78
  %print_dict_key1333.i = load double, ptr %dict_key_value_ptr1332.i, align 8
  %dict_values_base1339.i = load ptr, ptr %dict_values_slot.i, align 8
  %dict_value_ptr1340.i = getelementptr inbounds double, ptr %dict_values_base1339.i, i64 %78
  %print_dict_value1341.i = load double, ptr %dict_value_ptr1340.i, align 8
  %print_inline_number_call1346.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1333.i)
  %print_dict_colon1347.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1348.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1341.i)
  %print_dict_next1350.i = add nuw i32 %storemerge22222332.i, 1
  %print_dict_keep_going1324.i = icmp ult i32 %print_dict_next1350.i, %dict_len1317.i
  br i1 %print_dict_keep_going1324.i, label %print_dict_body1321.i, label %print_dict_after1322.i, !llvm.loop !9

print_dict_after1322.i:                           ; preds = %print_dict_body1321.i, %print_dict_body1321.lr.ph.i, %print_after1028.i
  %puts2223.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  %list_id1371.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1372.i = add i32 %list_id1371.i, 1
  store i32 %next_list_id1372.i, ptr @pyib_next_list_id, align 4
  %79 = sext i32 %list_id1371.i to i64
  %list_length_ptr1373.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %79
  store i32 0, ptr %list_length_ptr1373.i, align 4
  %list_capacity_ptr1374.i = getelementptr inbounds [16 x i32], ptr @pyib_list_capacities, i64 0, i64 %79
  store i32 8, ptr %list_capacity_ptr1374.i, align 4
  %list_values_alloc1375.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1376.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot1377.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %79
  %list_tag_base_slot1378.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_tag_ptrs, i64 0, i64 %79
  store ptr %list_values_alloc1375.i, ptr %list_value_base_slot1377.i, align 8
  store ptr %list_tags_alloc1376.i, ptr %list_tag_base_slot1378.i, align 8
  %list_len1382.i = load i32, ptr %list_length_ptr1373.i, align 4
  %list_capacity1385.i = load i32, ptr %list_capacity_ptr1374.i, align 4
  %list_needs_growth1386.not.i = icmp ult i32 %list_len1382.i, %list_capacity1385.i
  br i1 %list_needs_growth1386.not.i, label %list_grow_after1388.i, label %list_grow1387.i

list_grow1387.i:                                  ; preds = %print_dict_after1322.i
  %list_capacity_doubled1389.i = shl i32 %list_capacity1385.i, 1
  %list_required_capacity1390.i = add i32 %list_len1382.i, 1
  %list_new_capacity1392.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1389.i, i32 %list_required_capacity1390.i)
  %list_value_bytes1393.i = shl i32 %list_new_capacity1392.i, 3
  %list_tag_bytes1394.i = shl i32 %list_new_capacity1392.i, 2
  %new_list_values1399.i = tail call ptr @realloc(ptr %list_values_alloc1375.i, i32 %list_value_bytes1393.i)
  %new_list_tags1400.i = tail call ptr @realloc(ptr %list_tags_alloc1376.i, i32 %list_tag_bytes1394.i)
  store ptr %new_list_values1399.i, ptr %list_value_base_slot1377.i, align 8
  store ptr %new_list_tags1400.i, ptr %list_tag_base_slot1378.i, align 8
  store i32 %list_new_capacity1392.i, ptr %list_capacity_ptr1374.i, align 4
  br label %list_grow_after1388.i

list_grow_after1388.i:                            ; preds = %list_grow1387.i, %print_dict_after1322.i
  %list_value_base1403.i = load ptr, ptr %list_value_base_slot1377.i, align 8
  %80 = sext i32 %list_len1382.i to i64
  %list_value_ptr1404.i = getelementptr inbounds double, ptr %list_value_base1403.i, i64 %80
  %list_tag_base1406.i = load ptr, ptr %list_tag_base_slot1378.i, align 8
  %list_tag_ptr1407.i = getelementptr inbounds i32, ptr %list_tag_base1406.i, i64 %80
  store double 0.000000e+00, ptr %list_value_ptr1404.i, align 8
  store i32 4, ptr %list_tag_ptr1407.i, align 4
  %list_len_inc1408.i = add i32 %list_len1382.i, 1
  store i32 %list_len_inc1408.i, ptr %list_length_ptr1373.i, align 4
  %list_capacity1414.i = load i32, ptr %list_capacity_ptr1374.i, align 4
  %list_needs_growth1415.not.i = icmp ult i32 %list_len_inc1408.i, %list_capacity1414.i
  br i1 %list_needs_growth1415.not.i, label %list_grow_after1417.i, label %list_grow1416.i

list_grow1416.i:                                  ; preds = %list_grow_after1388.i
  %list_capacity_doubled1418.i = shl i32 %list_capacity1414.i, 1
  %list_required_capacity1419.i = add i32 %list_len1382.i, 2
  %list_new_capacity1421.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1418.i, i32 %list_required_capacity1419.i)
  %list_value_bytes1422.i = shl i32 %list_new_capacity1421.i, 3
  %list_tag_bytes1423.i = shl i32 %list_new_capacity1421.i, 2
  %new_list_values1428.i = tail call ptr @realloc(ptr %list_value_base1403.i, i32 %list_value_bytes1422.i)
  %new_list_tags1429.i = tail call ptr @realloc(ptr %list_tag_base1406.i, i32 %list_tag_bytes1423.i)
  store ptr %new_list_values1428.i, ptr %list_value_base_slot1377.i, align 8
  store ptr %new_list_tags1429.i, ptr %list_tag_base_slot1378.i, align 8
  store i32 %list_new_capacity1421.i, ptr %list_capacity_ptr1374.i, align 4
  br label %list_grow_after1417.i

list_grow_after1417.i:                            ; preds = %list_grow1416.i, %list_grow_after1388.i
  %list_value_base1432.i = load ptr, ptr %list_value_base_slot1377.i, align 8
  %81 = sext i32 %list_len_inc1408.i to i64
  %list_value_ptr1433.i = getelementptr inbounds double, ptr %list_value_base1432.i, i64 %81
  %list_tag_base1435.i = load ptr, ptr %list_tag_base_slot1378.i, align 8
  %list_tag_ptr1436.i = getelementptr inbounds i32, ptr %list_tag_base1435.i, i64 %81
  store double 1.000000e+00, ptr %list_value_ptr1433.i, align 8
  store i32 4, ptr %list_tag_ptr1436.i, align 4
  %list_len_inc1437.i = add i32 %list_len1382.i, 2
  store i32 %list_len_inc1437.i, ptr %list_length_ptr1373.i, align 4
  %dict_id1460.i = load i32, ptr @pyib_next_dict_id, align 4
  %next_dict_id1461.i = add i32 %dict_id1460.i, 1
  store i32 %next_dict_id1461.i, ptr @pyib_next_dict_id, align 4
  %82 = sext i32 %dict_id1460.i to i64
  %dict_length_ptr1462.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %82
  store i32 0, ptr %dict_length_ptr1462.i, align 4
  %dict_capacity_ptr1463.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_capacities, i64 0, i64 %82
  store i32 8, ptr %dict_capacity_ptr1463.i, align 4
  %dict_key_values_alloc1464.i = tail call ptr @malloc(i32 64)
  %dict_key_tags_alloc1465.i = tail call ptr @malloc(i32 32)
  %dict_values_alloc1466.i = tail call ptr @malloc(i32 64)
  %dict_value_tags_alloc1467.i = tail call ptr @malloc(i32 32)
  %dict_key_values_slot1468.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %82
  store ptr %dict_key_values_alloc1464.i, ptr %dict_key_values_slot1468.i, align 8
  %dict_key_tags_slot1469.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_tags, i64 0, i64 %82
  store ptr %dict_key_tags_alloc1465.i, ptr %dict_key_tags_slot1469.i, align 8
  %dict_values_slot1470.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %82
  store ptr %dict_values_alloc1466.i, ptr %dict_values_slot1470.i, align 8
  %dict_value_tags_slot1471.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_value_tags, i64 0, i64 %82
  store ptr %dict_value_tags_alloc1467.i, ptr %dict_value_tags_slot1471.i, align 8
  %list_value_base1475.i = load ptr, ptr %list_value_base_slot1377.i, align 8
  %list_tag_base1478.i = load ptr, ptr %list_tag_base_slot1378.i, align 8
  %list_value1480.i = load double, ptr %list_value_base1475.i, align 8
  %list_tag1481.i = load i32, ptr %list_tag_base1478.i, align 4
  %dict_len1484.i = load i32, ptr %dict_length_ptr1462.i, align 4
  %dict_find_keep_going14912335.not.i = icmp eq i32 %dict_len1484.i, 0
  br i1 %dict_find_keep_going14912335.not.i, label %dict_find_after1489.i, label %dict_find_body1488.i.preheader

dict_find_body1488.i.preheader:                   ; preds = %list_grow_after1417.i
  %xtraiter47 = and i32 %dict_len1484.i, 1
  %83 = icmp eq i32 %dict_len1484.i, 1
  br i1 %83, label %dict_find_after1489.i.loopexit.unr-lcssa, label %dict_find_body1488.i.preheader.new

dict_find_body1488.i.preheader.new:               ; preds = %dict_find_body1488.i.preheader
  %unroll_iter50 = and i32 %dict_len1484.i, -2
  br label %dict_find_body1488.i

dict_find_body1488.i:                             ; preds = %dict_find_body1488.i, %dict_find_body1488.i.preheader.new
  %dict_find_next150923332337.i = phi i32 [ 0, %dict_find_body1488.i.preheader.new ], [ %dict_find_next1509.i.1, %dict_find_body1488.i ]
  %dict_find_next_result150723342336.i = phi i32 [ -1, %dict_find_body1488.i.preheader.new ], [ %dict_find_next_result1507.i.1, %dict_find_body1488.i ]
  %niter51 = phi i32 [ 0, %dict_find_body1488.i.preheader.new ], [ %niter51.next.1, %dict_find_body1488.i ]
  %dict_find_not_found_yet1494.i = icmp eq i32 %dict_find_next_result150723342336.i, -1
  %84 = sext i32 %dict_find_next150923332337.i to i64
  %dict_key_value_ptr1497.i = getelementptr inbounds double, ptr %dict_key_values_alloc1464.i, i64 %84
  %dict_key_value1498.i = load double, ptr %dict_key_value_ptr1497.i, align 8
  %dict_key_tag_ptr1501.i = getelementptr inbounds i32, ptr %dict_key_tags_alloc1465.i, i64 %84
  %dict_key_tag1502.i = load i32, ptr %dict_key_tag_ptr1501.i, align 4
  %value_tag_eq1503.i = icmp eq i32 %dict_key_tag1502.i, %list_tag1481.i
  %value_eq1504.i = fcmp oeq double %dict_key_value1498.i, %list_value1480.i
  %runtime_eq1505.i = and i1 %value_eq1504.i, %value_tag_eq1503.i
  %dict_find_should_store1506.i = and i1 %dict_find_not_found_yet1494.i, %runtime_eq1505.i
  %dict_find_next_result1507.i = select i1 %dict_find_should_store1506.i, i32 %dict_find_next150923332337.i, i32 %dict_find_next_result150723342336.i
  %dict_find_next1509.i = or disjoint i32 %dict_find_next150923332337.i, 1
  %dict_find_not_found_yet1494.i.1 = icmp eq i32 %dict_find_next_result1507.i, -1
  %85 = sext i32 %dict_find_next1509.i to i64
  %dict_key_value_ptr1497.i.1 = getelementptr inbounds double, ptr %dict_key_values_alloc1464.i, i64 %85
  %dict_key_value1498.i.1 = load double, ptr %dict_key_value_ptr1497.i.1, align 8
  %dict_key_tag_ptr1501.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_alloc1465.i, i64 %85
  %dict_key_tag1502.i.1 = load i32, ptr %dict_key_tag_ptr1501.i.1, align 4
  %value_tag_eq1503.i.1 = icmp eq i32 %dict_key_tag1502.i.1, %list_tag1481.i
  %value_eq1504.i.1 = fcmp oeq double %dict_key_value1498.i.1, %list_value1480.i
  %runtime_eq1505.i.1 = and i1 %value_eq1504.i.1, %value_tag_eq1503.i.1
  %dict_find_should_store1506.i.1 = and i1 %dict_find_not_found_yet1494.i.1, %runtime_eq1505.i.1
  %dict_find_next_result1507.i.1 = select i1 %dict_find_should_store1506.i.1, i32 %dict_find_next1509.i, i32 %dict_find_next_result1507.i
  %dict_find_next1509.i.1 = add nuw i32 %dict_find_next150923332337.i, 2
  %niter51.next.1 = add i32 %niter51, 2
  %niter51.ncmp.1.not = icmp eq i32 %niter51.next.1, %unroll_iter50
  br i1 %niter51.ncmp.1.not, label %dict_find_after1489.i.loopexit.unr-lcssa, label %dict_find_body1488.i

dict_find_after1489.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1488.i, %dict_find_body1488.i.preheader
  %dict_find_next_result1507.i.lcssa.ph = phi i32 [ undef, %dict_find_body1488.i.preheader ], [ %dict_find_next_result1507.i.1, %dict_find_body1488.i ]
  %dict_find_next150923332337.i.unr = phi i32 [ 0, %dict_find_body1488.i.preheader ], [ %dict_find_next1509.i.1, %dict_find_body1488.i ]
  %dict_find_next_result150723342336.i.unr = phi i32 [ -1, %dict_find_body1488.i.preheader ], [ %dict_find_next_result1507.i.1, %dict_find_body1488.i ]
  %lcmp.mod48.not = icmp eq i32 %xtraiter47, 0
  br i1 %lcmp.mod48.not, label %dict_find_after1489.i, label %dict_find_body1488.i.epil

dict_find_body1488.i.epil:                        ; preds = %dict_find_after1489.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1494.i.epil = icmp eq i32 %dict_find_next_result150723342336.i.unr, -1
  %86 = sext i32 %dict_find_next150923332337.i.unr to i64
  %dict_key_value_ptr1497.i.epil = getelementptr inbounds double, ptr %dict_key_values_alloc1464.i, i64 %86
  %dict_key_value1498.i.epil = load double, ptr %dict_key_value_ptr1497.i.epil, align 8
  %dict_key_tag_ptr1501.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_alloc1465.i, i64 %86
  %dict_key_tag1502.i.epil = load i32, ptr %dict_key_tag_ptr1501.i.epil, align 4
  %value_tag_eq1503.i.epil = icmp eq i32 %dict_key_tag1502.i.epil, %list_tag1481.i
  %value_eq1504.i.epil = fcmp oeq double %dict_key_value1498.i.epil, %list_value1480.i
  %runtime_eq1505.i.epil = and i1 %value_eq1504.i.epil, %value_tag_eq1503.i.epil
  %dict_find_should_store1506.i.epil = and i1 %dict_find_not_found_yet1494.i.epil, %runtime_eq1505.i.epil
  %dict_find_next_result1507.i.epil = select i1 %dict_find_should_store1506.i.epil, i32 %dict_find_next150923332337.i.unr, i32 %dict_find_next_result150723342336.i.unr
  br label %dict_find_after1489.i

dict_find_after1489.i:                            ; preds = %dict_find_body1488.i.epil, %dict_find_after1489.i.loopexit.unr-lcssa, %list_grow_after1417.i
  %dict_find_next_result15072334.lcssa.i = phi i32 [ -1, %list_grow_after1417.i ], [ %dict_find_next_result1507.i.lcssa.ph, %dict_find_after1489.i.loopexit.unr-lcssa ], [ %dict_find_next_result1507.i.epil, %dict_find_body1488.i.epil ]
  %dict_not_found1511.i = icmp eq i32 %dict_find_next_result15072334.lcssa.i, -1
  %dict_capacity1513.i = load i32, ptr %dict_capacity_ptr1463.i, align 4
  %dict_needs_growth1514.not.i = icmp ult i32 %dict_len1484.i, %dict_capacity1513.i
  br i1 %dict_needs_growth1514.not.i, label %dict_grow_after1516.i, label %dict_grow1515.i

dict_grow1515.i:                                  ; preds = %dict_find_after1489.i
  %dict_capacity_doubled1517.i = shl i32 %dict_capacity1513.i, 1
  %dict_value_bytes1518.i = shl i32 %dict_capacity1513.i, 4
  %dict_tag_bytes1519.i = shl i32 %dict_capacity1513.i, 3
  %dict_key_values1525.i = tail call ptr @realloc(ptr %dict_key_values_alloc1464.i, i32 %dict_value_bytes1518.i)
  store ptr %dict_key_values1525.i, ptr %dict_key_values_slot1468.i, align 8
  %dict_key_tags1526.i = load ptr, ptr %dict_key_tags_slot1469.i, align 8
  %dict_key_tags1527.i = tail call ptr @realloc(ptr %dict_key_tags1526.i, i32 %dict_tag_bytes1519.i)
  store ptr %dict_key_tags1527.i, ptr %dict_key_tags_slot1469.i, align 8
  %dict_values1528.i = load ptr, ptr %dict_values_slot1470.i, align 8
  %dict_values1529.i = tail call ptr @realloc(ptr %dict_values1528.i, i32 %dict_value_bytes1518.i)
  store ptr %dict_values1529.i, ptr %dict_values_slot1470.i, align 8
  %dict_value_tags1530.i = load ptr, ptr %dict_value_tags_slot1471.i, align 8
  %dict_value_tags1531.i = tail call ptr @realloc(ptr %dict_value_tags1530.i, i32 %dict_tag_bytes1519.i)
  store ptr %dict_value_tags1531.i, ptr %dict_value_tags_slot1471.i, align 8
  store i32 %dict_capacity_doubled1517.i, ptr %dict_capacity_ptr1463.i, align 4
  br label %dict_grow_after1516.i

dict_grow_after1516.i:                            ; preds = %dict_grow1515.i, %dict_find_after1489.i
  %dict_store_index1532.i = select i1 %dict_not_found1511.i, i32 %dict_len1484.i, i32 %dict_find_next_result15072334.lcssa.i
  %dict_key_values_base1534.i = load ptr, ptr %dict_key_values_slot1468.i, align 8
  %87 = sext i32 %dict_store_index1532.i to i64
  %dict_key_value_ptr1535.i = getelementptr inbounds double, ptr %dict_key_values_base1534.i, i64 %87
  store double %list_value1480.i, ptr %dict_key_value_ptr1535.i, align 8
  %dict_key_tags_base1537.i = load ptr, ptr %dict_key_tags_slot1469.i, align 8
  %dict_key_tag_ptr1538.i = getelementptr inbounds i32, ptr %dict_key_tags_base1537.i, i64 %87
  store i32 %list_tag1481.i, ptr %dict_key_tag_ptr1538.i, align 4
  %dict_values_base1540.i = load ptr, ptr %dict_values_slot1470.i, align 8
  %dict_value_ptr1541.i = getelementptr inbounds double, ptr %dict_values_base1540.i, i64 %87
  store double 4.000000e+00, ptr %dict_value_ptr1541.i, align 8
  %dict_value_tags_base1543.i = load ptr, ptr %dict_value_tags_slot1471.i, align 8
  %dict_value_tag_ptr1544.i = getelementptr inbounds i32, ptr %dict_value_tags_base1543.i, i64 %87
  store i32 0, ptr %dict_value_tag_ptr1544.i, align 4
  %dict_len_inc1545.i = zext i1 %dict_not_found1511.i to i32
  %dict_next_len1546.i = add i32 %dict_len1484.i, %dict_len_inc1545.i
  store i32 %dict_next_len1546.i, ptr %dict_length_ptr1462.i, align 4
  %list_value_base1549.i = load ptr, ptr %list_value_base_slot1377.i, align 8
  %list_value_ptr1550.i = getelementptr inbounds double, ptr %list_value_base1549.i, i64 1
  %list_tag_base1552.i = load ptr, ptr %list_tag_base_slot1378.i, align 8
  %list_tag_ptr1553.i = getelementptr inbounds i32, ptr %list_tag_base1552.i, i64 1
  %list_value1554.i = load double, ptr %list_value_ptr1550.i, align 8
  %list_tag1555.i = load i32, ptr %list_tag_ptr1553.i, align 4
  %dict_find_keep_going15652342.not.i = icmp eq i32 %dict_next_len1546.i, 0
  br i1 %dict_find_keep_going15652342.not.i, label %dict_find_after1563.i, label %dict_find_body1562.i.preheader

dict_find_body1562.i.preheader:                   ; preds = %dict_grow_after1516.i
  %88 = add i32 %dict_len1484.i, %dict_len_inc1545.i
  %xtraiter52 = and i32 %dict_next_len1546.i, 1
  %89 = icmp eq i32 %88, 1
  br i1 %89, label %dict_find_after1563.i.loopexit.unr-lcssa, label %dict_find_body1562.i.preheader.new

dict_find_body1562.i.preheader.new:               ; preds = %dict_find_body1562.i.preheader
  %unroll_iter55 = and i32 %dict_next_len1546.i, -2
  br label %dict_find_body1562.i

dict_find_body1562.i:                             ; preds = %dict_find_body1562.i, %dict_find_body1562.i.preheader.new
  %dict_find_next158323402344.i = phi i32 [ 0, %dict_find_body1562.i.preheader.new ], [ %dict_find_next1583.i.1, %dict_find_body1562.i ]
  %dict_find_next_result158123412343.i = phi i32 [ -1, %dict_find_body1562.i.preheader.new ], [ %dict_find_next_result1581.i.1, %dict_find_body1562.i ]
  %niter56 = phi i32 [ 0, %dict_find_body1562.i.preheader.new ], [ %niter56.next.1, %dict_find_body1562.i ]
  %dict_find_not_found_yet1568.i = icmp eq i32 %dict_find_next_result158123412343.i, -1
  %90 = sext i32 %dict_find_next158323402344.i to i64
  %dict_key_value_ptr1571.i = getelementptr inbounds double, ptr %dict_key_values_base1534.i, i64 %90
  %dict_key_value1572.i = load double, ptr %dict_key_value_ptr1571.i, align 8
  %dict_key_tag_ptr1575.i = getelementptr inbounds i32, ptr %dict_key_tags_base1537.i, i64 %90
  %dict_key_tag1576.i = load i32, ptr %dict_key_tag_ptr1575.i, align 4
  %value_tag_eq1577.i = icmp eq i32 %dict_key_tag1576.i, %list_tag1555.i
  %value_eq1578.i = fcmp oeq double %dict_key_value1572.i, %list_value1554.i
  %runtime_eq1579.i = and i1 %value_eq1578.i, %value_tag_eq1577.i
  %dict_find_should_store1580.i = and i1 %dict_find_not_found_yet1568.i, %runtime_eq1579.i
  %dict_find_next_result1581.i = select i1 %dict_find_should_store1580.i, i32 %dict_find_next158323402344.i, i32 %dict_find_next_result158123412343.i
  %dict_find_next1583.i = or disjoint i32 %dict_find_next158323402344.i, 1
  %dict_find_not_found_yet1568.i.1 = icmp eq i32 %dict_find_next_result1581.i, -1
  %91 = sext i32 %dict_find_next1583.i to i64
  %dict_key_value_ptr1571.i.1 = getelementptr inbounds double, ptr %dict_key_values_base1534.i, i64 %91
  %dict_key_value1572.i.1 = load double, ptr %dict_key_value_ptr1571.i.1, align 8
  %dict_key_tag_ptr1575.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1537.i, i64 %91
  %dict_key_tag1576.i.1 = load i32, ptr %dict_key_tag_ptr1575.i.1, align 4
  %value_tag_eq1577.i.1 = icmp eq i32 %dict_key_tag1576.i.1, %list_tag1555.i
  %value_eq1578.i.1 = fcmp oeq double %dict_key_value1572.i.1, %list_value1554.i
  %runtime_eq1579.i.1 = and i1 %value_eq1578.i.1, %value_tag_eq1577.i.1
  %dict_find_should_store1580.i.1 = and i1 %dict_find_not_found_yet1568.i.1, %runtime_eq1579.i.1
  %dict_find_next_result1581.i.1 = select i1 %dict_find_should_store1580.i.1, i32 %dict_find_next1583.i, i32 %dict_find_next_result1581.i
  %dict_find_next1583.i.1 = add nuw i32 %dict_find_next158323402344.i, 2
  %niter56.next.1 = add i32 %niter56, 2
  %niter56.ncmp.1.not = icmp eq i32 %niter56.next.1, %unroll_iter55
  br i1 %niter56.ncmp.1.not, label %dict_find_after1563.i.loopexit.unr-lcssa, label %dict_find_body1562.i

dict_find_after1563.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1562.i, %dict_find_body1562.i.preheader
  %dict_find_next_result1581.i.lcssa.ph = phi i32 [ undef, %dict_find_body1562.i.preheader ], [ %dict_find_next_result1581.i.1, %dict_find_body1562.i ]
  %dict_find_next158323402344.i.unr = phi i32 [ 0, %dict_find_body1562.i.preheader ], [ %dict_find_next1583.i.1, %dict_find_body1562.i ]
  %dict_find_next_result158123412343.i.unr = phi i32 [ -1, %dict_find_body1562.i.preheader ], [ %dict_find_next_result1581.i.1, %dict_find_body1562.i ]
  %lcmp.mod53.not = icmp eq i32 %xtraiter52, 0
  br i1 %lcmp.mod53.not, label %dict_find_after1563.i, label %dict_find_body1562.i.epil

dict_find_body1562.i.epil:                        ; preds = %dict_find_after1563.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1568.i.epil = icmp eq i32 %dict_find_next_result158123412343.i.unr, -1
  %92 = sext i32 %dict_find_next158323402344.i.unr to i64
  %dict_key_value_ptr1571.i.epil = getelementptr inbounds double, ptr %dict_key_values_base1534.i, i64 %92
  %dict_key_value1572.i.epil = load double, ptr %dict_key_value_ptr1571.i.epil, align 8
  %dict_key_tag_ptr1575.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1537.i, i64 %92
  %dict_key_tag1576.i.epil = load i32, ptr %dict_key_tag_ptr1575.i.epil, align 4
  %value_tag_eq1577.i.epil = icmp eq i32 %dict_key_tag1576.i.epil, %list_tag1555.i
  %value_eq1578.i.epil = fcmp oeq double %dict_key_value1572.i.epil, %list_value1554.i
  %runtime_eq1579.i.epil = and i1 %value_eq1578.i.epil, %value_tag_eq1577.i.epil
  %dict_find_should_store1580.i.epil = and i1 %dict_find_not_found_yet1568.i.epil, %runtime_eq1579.i.epil
  %dict_find_next_result1581.i.epil = select i1 %dict_find_should_store1580.i.epil, i32 %dict_find_next158323402344.i.unr, i32 %dict_find_next_result158123412343.i.unr
  br label %dict_find_after1563.i

dict_find_after1563.i:                            ; preds = %dict_find_body1562.i.epil, %dict_find_after1563.i.loopexit.unr-lcssa, %dict_grow_after1516.i
  %dict_find_next_result15812341.lcssa.i = phi i32 [ -1, %dict_grow_after1516.i ], [ %dict_find_next_result1581.i.lcssa.ph, %dict_find_after1563.i.loopexit.unr-lcssa ], [ %dict_find_next_result1581.i.epil, %dict_find_body1562.i.epil ]
  %dict_not_found1585.i = icmp eq i32 %dict_find_next_result15812341.lcssa.i, -1
  %dict_capacity1587.i = load i32, ptr %dict_capacity_ptr1463.i, align 4
  %dict_needs_growth1588.not.i = icmp ult i32 %dict_next_len1546.i, %dict_capacity1587.i
  br i1 %dict_needs_growth1588.not.i, label %dict_grow_after1590.i, label %dict_grow1589.i

dict_grow1589.i:                                  ; preds = %dict_find_after1563.i
  %dict_capacity_doubled1591.i = shl i32 %dict_capacity1587.i, 1
  %dict_value_bytes1592.i = shl i32 %dict_capacity1587.i, 4
  %dict_tag_bytes1593.i = shl i32 %dict_capacity1587.i, 3
  %dict_key_values1599.i = tail call ptr @realloc(ptr %dict_key_values_base1534.i, i32 %dict_value_bytes1592.i)
  store ptr %dict_key_values1599.i, ptr %dict_key_values_slot1468.i, align 8
  %dict_key_tags1600.i = load ptr, ptr %dict_key_tags_slot1469.i, align 8
  %dict_key_tags1601.i = tail call ptr @realloc(ptr %dict_key_tags1600.i, i32 %dict_tag_bytes1593.i)
  store ptr %dict_key_tags1601.i, ptr %dict_key_tags_slot1469.i, align 8
  %dict_values1602.i = load ptr, ptr %dict_values_slot1470.i, align 8
  %dict_values1603.i = tail call ptr @realloc(ptr %dict_values1602.i, i32 %dict_value_bytes1592.i)
  store ptr %dict_values1603.i, ptr %dict_values_slot1470.i, align 8
  %dict_value_tags1604.i = load ptr, ptr %dict_value_tags_slot1471.i, align 8
  %dict_value_tags1605.i = tail call ptr @realloc(ptr %dict_value_tags1604.i, i32 %dict_tag_bytes1593.i)
  store ptr %dict_value_tags1605.i, ptr %dict_value_tags_slot1471.i, align 8
  store i32 %dict_capacity_doubled1591.i, ptr %dict_capacity_ptr1463.i, align 4
  br label %dict_grow_after1590.i

dict_grow_after1590.i:                            ; preds = %dict_grow1589.i, %dict_find_after1563.i
  %dict_store_index1606.i = select i1 %dict_not_found1585.i, i32 %dict_next_len1546.i, i32 %dict_find_next_result15812341.lcssa.i
  %dict_key_values_base1608.i = load ptr, ptr %dict_key_values_slot1468.i, align 8
  %93 = sext i32 %dict_store_index1606.i to i64
  %dict_key_value_ptr1609.i = getelementptr inbounds double, ptr %dict_key_values_base1608.i, i64 %93
  store double %list_value1554.i, ptr %dict_key_value_ptr1609.i, align 8
  %dict_key_tags_base1611.i = load ptr, ptr %dict_key_tags_slot1469.i, align 8
  %dict_key_tag_ptr1612.i = getelementptr inbounds i32, ptr %dict_key_tags_base1611.i, i64 %93
  store i32 %list_tag1555.i, ptr %dict_key_tag_ptr1612.i, align 4
  %dict_values_base1614.i = load ptr, ptr %dict_values_slot1470.i, align 8
  %dict_value_ptr1615.i = getelementptr inbounds double, ptr %dict_values_base1614.i, i64 %93
  store double 5.000000e+00, ptr %dict_value_ptr1615.i, align 8
  %dict_value_tags_base1617.i = load ptr, ptr %dict_value_tags_slot1471.i, align 8
  %dict_value_tag_ptr1618.i = getelementptr inbounds i32, ptr %dict_value_tags_base1617.i, i64 %93
  store i32 0, ptr %dict_value_tag_ptr1618.i, align 4
  %dict_len_inc1619.i = zext i1 %dict_not_found1585.i to i32
  %dict_next_len1620.i = add i32 %dict_next_len1546.i, %dict_len_inc1619.i
  store i32 %dict_next_len1620.i, ptr %dict_length_ptr1462.i, align 4
  %dict_find_keep_going16632349.not.i = icmp eq i32 %dict_next_len1620.i, 0
  br i1 %dict_find_keep_going16632349.not.i, label %dict_find_after1661.i, label %dict_find_body1660.i.preheader

dict_find_body1660.i.preheader:                   ; preds = %dict_grow_after1590.i
  %94 = add i32 %dict_len1484.i, %dict_len_inc1545.i
  %95 = add i32 %94, %dict_len_inc1619.i
  %xtraiter57 = and i32 %dict_next_len1620.i, 1
  %96 = icmp eq i32 %95, 1
  br i1 %96, label %dict_find_after1661.i.loopexit.unr-lcssa, label %dict_find_body1660.i.preheader.new

dict_find_body1660.i.preheader.new:               ; preds = %dict_find_body1660.i.preheader
  %unroll_iter60 = and i32 %dict_next_len1620.i, -2
  br label %dict_find_body1660.i

dict_find_body1660.i:                             ; preds = %dict_find_body1660.i, %dict_find_body1660.i.preheader.new
  %dict_find_next168123472351.i = phi i32 [ 0, %dict_find_body1660.i.preheader.new ], [ %dict_find_next1681.i.1, %dict_find_body1660.i ]
  %dict_find_next_result167923482350.i = phi i32 [ -1, %dict_find_body1660.i.preheader.new ], [ %dict_find_next_result1679.i.1, %dict_find_body1660.i ]
  %niter61 = phi i32 [ 0, %dict_find_body1660.i.preheader.new ], [ %niter61.next.1, %dict_find_body1660.i ]
  %dict_find_not_found_yet1666.i = icmp eq i32 %dict_find_next_result167923482350.i, -1
  %97 = sext i32 %dict_find_next168123472351.i to i64
  %dict_key_value_ptr1669.i = getelementptr inbounds double, ptr %dict_key_values_base1608.i, i64 %97
  %dict_key_value1670.i = load double, ptr %dict_key_value_ptr1669.i, align 8
  %dict_key_tag_ptr1673.i = getelementptr inbounds i32, ptr %dict_key_tags_base1611.i, i64 %97
  %dict_key_tag1674.i = load i32, ptr %dict_key_tag_ptr1673.i, align 4
  %value_tag_eq1675.i = icmp eq i32 %dict_key_tag1674.i, 4
  %value_eq1676.i = fcmp oeq double %dict_key_value1670.i, 0.000000e+00
  %runtime_eq1677.i = and i1 %value_eq1676.i, %value_tag_eq1675.i
  %dict_find_should_store1678.i = and i1 %dict_find_not_found_yet1666.i, %runtime_eq1677.i
  %dict_find_next_result1679.i = select i1 %dict_find_should_store1678.i, i32 %dict_find_next168123472351.i, i32 %dict_find_next_result167923482350.i
  %dict_find_next1681.i = or disjoint i32 %dict_find_next168123472351.i, 1
  %dict_find_not_found_yet1666.i.1 = icmp eq i32 %dict_find_next_result1679.i, -1
  %98 = sext i32 %dict_find_next1681.i to i64
  %dict_key_value_ptr1669.i.1 = getelementptr inbounds double, ptr %dict_key_values_base1608.i, i64 %98
  %dict_key_value1670.i.1 = load double, ptr %dict_key_value_ptr1669.i.1, align 8
  %dict_key_tag_ptr1673.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1611.i, i64 %98
  %dict_key_tag1674.i.1 = load i32, ptr %dict_key_tag_ptr1673.i.1, align 4
  %value_tag_eq1675.i.1 = icmp eq i32 %dict_key_tag1674.i.1, 4
  %value_eq1676.i.1 = fcmp oeq double %dict_key_value1670.i.1, 0.000000e+00
  %runtime_eq1677.i.1 = and i1 %value_eq1676.i.1, %value_tag_eq1675.i.1
  %dict_find_should_store1678.i.1 = and i1 %dict_find_not_found_yet1666.i.1, %runtime_eq1677.i.1
  %dict_find_next_result1679.i.1 = select i1 %dict_find_should_store1678.i.1, i32 %dict_find_next1681.i, i32 %dict_find_next_result1679.i
  %dict_find_next1681.i.1 = add nuw i32 %dict_find_next168123472351.i, 2
  %niter61.next.1 = add i32 %niter61, 2
  %niter61.ncmp.1.not = icmp eq i32 %niter61.next.1, %unroll_iter60
  br i1 %niter61.ncmp.1.not, label %dict_find_after1661.i.loopexit.unr-lcssa, label %dict_find_body1660.i

dict_find_after1661.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1660.i, %dict_find_body1660.i.preheader
  %dict_find_next_result1679.i.lcssa.ph = phi i32 [ undef, %dict_find_body1660.i.preheader ], [ %dict_find_next_result1679.i.1, %dict_find_body1660.i ]
  %dict_find_next168123472351.i.unr = phi i32 [ 0, %dict_find_body1660.i.preheader ], [ %dict_find_next1681.i.1, %dict_find_body1660.i ]
  %dict_find_next_result167923482350.i.unr = phi i32 [ -1, %dict_find_body1660.i.preheader ], [ %dict_find_next_result1679.i.1, %dict_find_body1660.i ]
  %lcmp.mod58.not = icmp eq i32 %xtraiter57, 0
  br i1 %lcmp.mod58.not, label %dict_find_after1661.i, label %dict_find_body1660.i.epil

dict_find_body1660.i.epil:                        ; preds = %dict_find_after1661.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1666.i.epil = icmp eq i32 %dict_find_next_result167923482350.i.unr, -1
  %99 = sext i32 %dict_find_next168123472351.i.unr to i64
  %dict_key_value_ptr1669.i.epil = getelementptr inbounds double, ptr %dict_key_values_base1608.i, i64 %99
  %dict_key_value1670.i.epil = load double, ptr %dict_key_value_ptr1669.i.epil, align 8
  %dict_key_tag_ptr1673.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1611.i, i64 %99
  %dict_key_tag1674.i.epil = load i32, ptr %dict_key_tag_ptr1673.i.epil, align 4
  %value_tag_eq1675.i.epil = icmp eq i32 %dict_key_tag1674.i.epil, 4
  %value_eq1676.i.epil = fcmp oeq double %dict_key_value1670.i.epil, 0.000000e+00
  %runtime_eq1677.i.epil = and i1 %value_eq1676.i.epil, %value_tag_eq1675.i.epil
  %dict_find_should_store1678.i.epil = and i1 %dict_find_not_found_yet1666.i.epil, %runtime_eq1677.i.epil
  %dict_find_next_result1679.i.epil = select i1 %dict_find_should_store1678.i.epil, i32 %dict_find_next168123472351.i.unr, i32 %dict_find_next_result167923482350.i.unr
  br label %dict_find_after1661.i

dict_find_after1661.i:                            ; preds = %dict_find_body1660.i.epil, %dict_find_after1661.i.loopexit.unr-lcssa, %dict_grow_after1590.i
  %dict_find_next_result16792348.lcssa.i = phi i32 [ -1, %dict_grow_after1590.i ], [ %dict_find_next_result1679.i.lcssa.ph, %dict_find_after1661.i.loopexit.unr-lcssa ], [ %dict_find_next_result1679.i.epil, %dict_find_body1660.i.epil ]
  %100 = sext i32 %dict_find_next_result16792348.lcssa.i to i64
  %dict_value_ptr1685.i = getelementptr inbounds double, ptr %dict_values_base1614.i, i64 %100
  %dict_value_tag_ptr1688.i = getelementptr inbounds i32, ptr %dict_value_tags_base1617.i, i64 %100
  %dict_value1689.i = load double, ptr %dict_value_ptr1685.i, align 8
  %dict_value_tag1690.i = load i32, ptr %dict_value_tag_ptr1688.i, align 4
  switch i32 %dict_value_tag1690.i, label %print_number1705.i [
    i32 1, label %print_bool1701.i
    i32 5, label %print_list1703.i
    i32 6, label %print_dict1704.i
    i32 4, label %print_string1702.i
  ]

print_bool1701.i:                                 ; preds = %dict_find_after1661.i
  %bool_true1714.i = fcmp ueq double %dict_value1689.i, 0.000000e+00
  br i1 %bool_true1714.i, label %print_false1716.i, label %print_true1715.i

print_string1702.i:                               ; preds = %dict_find_after1661.i
  %string_id1719.i = fptoui double %dict_value1689.i to i32
  switch i32 %string_id1719.i, label %print_after1706.i [
    i32 0, label %print_string_01721.i
    i32 1, label %print_string_11722.i
  ]

print_list1703.i:                                 ; preds = %dict_find_after1661.i
  %putchar2229.i = tail call i32 @putchar(i32 91)
  %list_len_id1726.i = fptoui double %dict_value1689.i to i32
  %101 = sext i32 %list_len_id1726.i to i64
  %list_length_ptr1727.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %101
  %list_len1728.i = load i32, ptr %list_length_ptr1727.i, align 4
  %print_list_keep_going17342356.not.i = icmp eq i32 %list_len1728.i, 0
  br i1 %print_list_keep_going17342356.not.i, label %print_list_after1732.i, label %print_list_body1731.lr.ph.i

print_list_body1731.lr.ph.i:                      ; preds = %print_list1703.i
  %list_value_base_slot1741.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %101
  %list_value_base1742.peel.i = load ptr, ptr %list_value_base_slot1741.i, align 8
  %list_value1747.peel.i = load double, ptr %list_value_base1742.peel.i, align 8
  %print_inline_number_call1749.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value1747.peel.i)
  %print_list_keep_going1734.peel.not.i = icmp eq i32 %list_len1728.i, 1
  br i1 %print_list_keep_going1734.peel.not.i, label %print_list_after1732.i, label %print_list_body1731.i

print_dict1704.i:                                 ; preds = %dict_find_after1661.i
  %putchar2226.i = tail call i32 @putchar(i32 123)
  %dict_len_id1754.i = fptoui double %dict_value1689.i to i32
  %102 = sext i32 %dict_len_id1754.i to i64
  %dict_length_ptr1755.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %102
  %dict_len1756.i = load i32, ptr %dict_length_ptr1755.i, align 4
  %print_dict_keep_going17632354.not.i = icmp eq i32 %dict_len1756.i, 0
  br i1 %print_dict_keep_going17632354.not.i, label %print_dict_after1761.i, label %print_dict_body1760.lr.ph.i

print_dict_body1760.lr.ph.i:                      ; preds = %print_dict1704.i
  %dict_key_values_slot1769.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %102
  %dict_values_slot1777.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %102
  %dict_key_values_base1770.peel.i = load ptr, ptr %dict_key_values_slot1769.i, align 8
  %print_dict_key1772.peel.i = load double, ptr %dict_key_values_base1770.peel.i, align 8
  %dict_values_base1778.peel.i = load ptr, ptr %dict_values_slot1777.i, align 8
  %print_dict_value1780.peel.i = load double, ptr %dict_values_base1778.peel.i, align 8
  %print_inline_number_call1785.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1772.peel.i)
  %print_dict_colon1786.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1787.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1780.peel.i)
  %print_dict_keep_going1763.peel.not.i = icmp eq i32 %dict_len1756.i, 1
  br i1 %print_dict_keep_going1763.peel.not.i, label %print_dict_after1761.i, label %print_dict_body1760.i

print_number1705.i:                               ; preds = %dict_find_after1661.i
  %print_number_call1791.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value1689.i)
  br label %print_after1706.i

print_after1706.i:                                ; preds = %print_dict_after1761.i, %print_list_after1732.i, %print_string_11722.i, %print_string_01721.i, %print_false1716.i, %print_true1715.i, %print_number1705.i, %print_string1702.i
  %dict_len1836.i = load i32, ptr %dict_length_ptr1462.i, align 4
  %dict_find_keep_going18432360.not.i = icmp eq i32 %dict_len1836.i, 0
  br i1 %dict_find_keep_going18432360.not.i, label %dict_find_after1841.i, label %dict_find_body1840.lr.ph.i

dict_find_body1840.lr.ph.i:                       ; preds = %print_after1706.i
  %dict_key_values_base1848.i = load ptr, ptr %dict_key_values_slot1468.i, align 8
  %dict_key_tags_base1852.i = load ptr, ptr %dict_key_tags_slot1469.i, align 8
  %xtraiter62 = and i32 %dict_len1836.i, 1
  %103 = icmp eq i32 %dict_len1836.i, 1
  br i1 %103, label %dict_find_after1841.i.loopexit.unr-lcssa, label %dict_find_body1840.lr.ph.i.new

dict_find_body1840.lr.ph.i.new:                   ; preds = %dict_find_body1840.lr.ph.i
  %unroll_iter65 = and i32 %dict_len1836.i, -2
  br label %dict_find_body1840.i

print_true1715.i:                                 ; preds = %print_bool1701.i
  %puts2233.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %print_after1706.i

print_false1716.i:                                ; preds = %print_bool1701.i
  %puts2232.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %print_after1706.i

print_string_01721.i:                             ; preds = %print_string1702.i
  %puts2225.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %print_after1706.i

print_string_11722.i:                             ; preds = %print_string1702.i
  %puts2224.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %print_after1706.i

print_list_body1731.i:                            ; preds = %print_list_body1731.lr.ph.i, %print_list_body1731.i
  %storemerge22302357.i = phi i32 [ %print_list_next1751.i, %print_list_body1731.i ], [ 1, %print_list_body1731.lr.ph.i ]
  %print_list_comma_call1739.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %list_value_base1742.i = load ptr, ptr %list_value_base_slot1741.i, align 8
  %104 = sext i32 %storemerge22302357.i to i64
  %list_value_ptr1743.i = getelementptr inbounds double, ptr %list_value_base1742.i, i64 %104
  %list_value1747.i = load double, ptr %list_value_ptr1743.i, align 8
  %print_inline_number_call1749.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value1747.i)
  %print_list_next1751.i = add nuw i32 %storemerge22302357.i, 1
  %print_list_keep_going1734.i = icmp ult i32 %print_list_next1751.i, %list_len1728.i
  br i1 %print_list_keep_going1734.i, label %print_list_body1731.i, label %print_list_after1732.i, !llvm.loop !10

print_list_after1732.i:                           ; preds = %print_list_body1731.i, %print_list_body1731.lr.ph.i, %print_list1703.i
  %puts2231.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %print_after1706.i

print_dict_body1760.i:                            ; preds = %print_dict_body1760.lr.ph.i, %print_dict_body1760.i
  %storemerge22272355.i = phi i32 [ %print_dict_next1789.i, %print_dict_body1760.i ], [ 1, %print_dict_body1760.lr.ph.i ]
  %print_dict_comma_call1768.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_values_base1770.i = load ptr, ptr %dict_key_values_slot1769.i, align 8
  %105 = sext i32 %storemerge22272355.i to i64
  %dict_key_value_ptr1771.i = getelementptr inbounds double, ptr %dict_key_values_base1770.i, i64 %105
  %print_dict_key1772.i = load double, ptr %dict_key_value_ptr1771.i, align 8
  %dict_values_base1778.i = load ptr, ptr %dict_values_slot1777.i, align 8
  %dict_value_ptr1779.i = getelementptr inbounds double, ptr %dict_values_base1778.i, i64 %105
  %print_dict_value1780.i = load double, ptr %dict_value_ptr1779.i, align 8
  %print_inline_number_call1785.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key1772.i)
  %print_dict_colon1786.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call1787.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value1780.i)
  %print_dict_next1789.i = add nuw i32 %storemerge22272355.i, 1
  %print_dict_keep_going1763.i = icmp ult i32 %print_dict_next1789.i, %dict_len1756.i
  br i1 %print_dict_keep_going1763.i, label %print_dict_body1760.i, label %print_dict_after1761.i, !llvm.loop !11

print_dict_after1761.i:                           ; preds = %print_dict_body1760.i, %print_dict_body1760.lr.ph.i, %print_dict1704.i
  %puts2228.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %print_after1706.i

dict_find_body1840.i:                             ; preds = %dict_find_body1840.i, %dict_find_body1840.lr.ph.i.new
  %dict_find_next186123582362.i = phi i32 [ 0, %dict_find_body1840.lr.ph.i.new ], [ %dict_find_next1861.i.1, %dict_find_body1840.i ]
  %dict_find_next_result185923592361.i = phi i32 [ -1, %dict_find_body1840.lr.ph.i.new ], [ %dict_find_next_result1859.i.1, %dict_find_body1840.i ]
  %niter66 = phi i32 [ 0, %dict_find_body1840.lr.ph.i.new ], [ %niter66.next.1, %dict_find_body1840.i ]
  %dict_find_not_found_yet1846.i = icmp eq i32 %dict_find_next_result185923592361.i, -1
  %106 = sext i32 %dict_find_next186123582362.i to i64
  %dict_key_value_ptr1849.i = getelementptr inbounds double, ptr %dict_key_values_base1848.i, i64 %106
  %dict_key_value1850.i = load double, ptr %dict_key_value_ptr1849.i, align 8
  %dict_key_tag_ptr1853.i = getelementptr inbounds i32, ptr %dict_key_tags_base1852.i, i64 %106
  %dict_key_tag1854.i = load i32, ptr %dict_key_tag_ptr1853.i, align 4
  %value_tag_eq1855.i = icmp eq i32 %dict_key_tag1854.i, 4
  %value_eq1856.i = fcmp oeq double %dict_key_value1850.i, 1.000000e+00
  %runtime_eq1857.i = and i1 %value_eq1856.i, %value_tag_eq1855.i
  %dict_find_should_store1858.i = and i1 %dict_find_not_found_yet1846.i, %runtime_eq1857.i
  %dict_find_next_result1859.i = select i1 %dict_find_should_store1858.i, i32 %dict_find_next186123582362.i, i32 %dict_find_next_result185923592361.i
  %dict_find_next1861.i = or disjoint i32 %dict_find_next186123582362.i, 1
  %dict_find_not_found_yet1846.i.1 = icmp eq i32 %dict_find_next_result1859.i, -1
  %107 = sext i32 %dict_find_next1861.i to i64
  %dict_key_value_ptr1849.i.1 = getelementptr inbounds double, ptr %dict_key_values_base1848.i, i64 %107
  %dict_key_value1850.i.1 = load double, ptr %dict_key_value_ptr1849.i.1, align 8
  %dict_key_tag_ptr1853.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1852.i, i64 %107
  %dict_key_tag1854.i.1 = load i32, ptr %dict_key_tag_ptr1853.i.1, align 4
  %value_tag_eq1855.i.1 = icmp eq i32 %dict_key_tag1854.i.1, 4
  %value_eq1856.i.1 = fcmp oeq double %dict_key_value1850.i.1, 1.000000e+00
  %runtime_eq1857.i.1 = and i1 %value_eq1856.i.1, %value_tag_eq1855.i.1
  %dict_find_should_store1858.i.1 = and i1 %dict_find_not_found_yet1846.i.1, %runtime_eq1857.i.1
  %dict_find_next_result1859.i.1 = select i1 %dict_find_should_store1858.i.1, i32 %dict_find_next1861.i, i32 %dict_find_next_result1859.i
  %dict_find_next1861.i.1 = add nuw i32 %dict_find_next186123582362.i, 2
  %niter66.next.1 = add i32 %niter66, 2
  %niter66.ncmp.1.not = icmp eq i32 %niter66.next.1, %unroll_iter65
  br i1 %niter66.ncmp.1.not, label %dict_find_after1841.i.loopexit.unr-lcssa, label %dict_find_body1840.i

dict_find_after1841.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1840.i, %dict_find_body1840.lr.ph.i
  %dict_find_next_result1859.i.lcssa.ph = phi i32 [ undef, %dict_find_body1840.lr.ph.i ], [ %dict_find_next_result1859.i.1, %dict_find_body1840.i ]
  %dict_find_next186123582362.i.unr = phi i32 [ 0, %dict_find_body1840.lr.ph.i ], [ %dict_find_next1861.i.1, %dict_find_body1840.i ]
  %dict_find_next_result185923592361.i.unr = phi i32 [ -1, %dict_find_body1840.lr.ph.i ], [ %dict_find_next_result1859.i.1, %dict_find_body1840.i ]
  %lcmp.mod63.not = icmp eq i32 %xtraiter62, 0
  br i1 %lcmp.mod63.not, label %dict_find_after1841.i, label %dict_find_body1840.i.epil

dict_find_body1840.i.epil:                        ; preds = %dict_find_after1841.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1846.i.epil = icmp eq i32 %dict_find_next_result185923592361.i.unr, -1
  %108 = sext i32 %dict_find_next186123582362.i.unr to i64
  %dict_key_value_ptr1849.i.epil = getelementptr inbounds double, ptr %dict_key_values_base1848.i, i64 %108
  %dict_key_value1850.i.epil = load double, ptr %dict_key_value_ptr1849.i.epil, align 8
  %dict_key_tag_ptr1853.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1852.i, i64 %108
  %dict_key_tag1854.i.epil = load i32, ptr %dict_key_tag_ptr1853.i.epil, align 4
  %value_tag_eq1855.i.epil = icmp eq i32 %dict_key_tag1854.i.epil, 4
  %value_eq1856.i.epil = fcmp oeq double %dict_key_value1850.i.epil, 1.000000e+00
  %runtime_eq1857.i.epil = and i1 %value_eq1856.i.epil, %value_tag_eq1855.i.epil
  %dict_find_should_store1858.i.epil = and i1 %dict_find_not_found_yet1846.i.epil, %runtime_eq1857.i.epil
  %dict_find_next_result1859.i.epil = select i1 %dict_find_should_store1858.i.epil, i32 %dict_find_next186123582362.i.unr, i32 %dict_find_next_result185923592361.i.unr
  br label %dict_find_after1841.i

dict_find_after1841.i:                            ; preds = %dict_find_body1840.i.epil, %dict_find_after1841.i.loopexit.unr-lcssa, %print_after1706.i
  %dict_find_next_result18592359.lcssa.i = phi i32 [ -1, %print_after1706.i ], [ %dict_find_next_result1859.i.lcssa.ph, %dict_find_after1841.i.loopexit.unr-lcssa ], [ %dict_find_next_result1859.i.epil, %dict_find_body1840.i.epil ]
  %dict_not_found1863.i = icmp eq i32 %dict_find_next_result18592359.lcssa.i, -1
  %dict_capacity1865.i = load i32, ptr %dict_capacity_ptr1463.i, align 4
  %dict_needs_growth1866.not.i = icmp ult i32 %dict_len1836.i, %dict_capacity1865.i
  br i1 %dict_needs_growth1866.not.i, label %dict_grow_after1868.i, label %dict_grow1867.i

dict_grow1867.i:                                  ; preds = %dict_find_after1841.i
  %dict_capacity_doubled1869.i = shl i32 %dict_capacity1865.i, 1
  %dict_value_bytes1870.i = shl i32 %dict_capacity1865.i, 4
  %dict_tag_bytes1871.i = shl i32 %dict_capacity1865.i, 3
  %dict_key_values1876.i = load ptr, ptr %dict_key_values_slot1468.i, align 8
  %dict_key_values1877.i = tail call ptr @realloc(ptr %dict_key_values1876.i, i32 %dict_value_bytes1870.i)
  store ptr %dict_key_values1877.i, ptr %dict_key_values_slot1468.i, align 8
  %dict_key_tags1878.i = load ptr, ptr %dict_key_tags_slot1469.i, align 8
  %dict_key_tags1879.i = tail call ptr @realloc(ptr %dict_key_tags1878.i, i32 %dict_tag_bytes1871.i)
  store ptr %dict_key_tags1879.i, ptr %dict_key_tags_slot1469.i, align 8
  %dict_values1880.i = load ptr, ptr %dict_values_slot1470.i, align 8
  %dict_values1881.i = tail call ptr @realloc(ptr %dict_values1880.i, i32 %dict_value_bytes1870.i)
  store ptr %dict_values1881.i, ptr %dict_values_slot1470.i, align 8
  %dict_value_tags1882.i = load ptr, ptr %dict_value_tags_slot1471.i, align 8
  %dict_value_tags1883.i = tail call ptr @realloc(ptr %dict_value_tags1882.i, i32 %dict_tag_bytes1871.i)
  store ptr %dict_value_tags1883.i, ptr %dict_value_tags_slot1471.i, align 8
  store i32 %dict_capacity_doubled1869.i, ptr %dict_capacity_ptr1463.i, align 4
  br label %dict_grow_after1868.i

dict_grow_after1868.i:                            ; preds = %dict_grow1867.i, %dict_find_after1841.i
  %dict_store_index1884.i = select i1 %dict_not_found1863.i, i32 %dict_len1836.i, i32 %dict_find_next_result18592359.lcssa.i
  %dict_key_values_base1886.i = load ptr, ptr %dict_key_values_slot1468.i, align 8
  %109 = sext i32 %dict_store_index1884.i to i64
  %dict_key_value_ptr1887.i = getelementptr inbounds double, ptr %dict_key_values_base1886.i, i64 %109
  store double 1.000000e+00, ptr %dict_key_value_ptr1887.i, align 8
  %dict_key_tags_base1889.i = load ptr, ptr %dict_key_tags_slot1469.i, align 8
  %dict_key_tag_ptr1890.i = getelementptr inbounds i32, ptr %dict_key_tags_base1889.i, i64 %109
  store i32 4, ptr %dict_key_tag_ptr1890.i, align 4
  %dict_values_base1892.i = load ptr, ptr %dict_values_slot1470.i, align 8
  %dict_value_ptr1893.i = getelementptr inbounds double, ptr %dict_values_base1892.i, i64 %109
  store double 8.000000e+00, ptr %dict_value_ptr1893.i, align 8
  %dict_value_tags_base1895.i = load ptr, ptr %dict_value_tags_slot1471.i, align 8
  %dict_value_tag_ptr1896.i = getelementptr inbounds i32, ptr %dict_value_tags_base1895.i, i64 %109
  store i32 0, ptr %dict_value_tag_ptr1896.i, align 4
  %dict_len_inc1897.i = zext i1 %dict_not_found1863.i to i32
  %dict_next_len1898.i = add i32 %dict_len1836.i, %dict_len_inc1897.i
  store i32 %dict_next_len1898.i, ptr %dict_length_ptr1462.i, align 4
  %dict_find_keep_going19312367.not.i = icmp eq i32 %dict_next_len1898.i, 0
  br i1 %dict_find_keep_going19312367.not.i, label %dict_find_after1929.i, label %dict_find_body1928.i.preheader

dict_find_body1928.i.preheader:                   ; preds = %dict_grow_after1868.i
  %110 = add i32 %dict_len1836.i, %dict_len_inc1897.i
  %xtraiter67 = and i32 %dict_next_len1898.i, 1
  %111 = icmp eq i32 %110, 1
  br i1 %111, label %dict_find_after1929.i.loopexit.unr-lcssa, label %dict_find_body1928.i.preheader.new

dict_find_body1928.i.preheader.new:               ; preds = %dict_find_body1928.i.preheader
  %unroll_iter70 = and i32 %dict_next_len1898.i, -2
  br label %dict_find_body1928.i

dict_find_body1928.i:                             ; preds = %dict_find_body1928.i, %dict_find_body1928.i.preheader.new
  %dict_find_next194923652369.i = phi i32 [ 0, %dict_find_body1928.i.preheader.new ], [ %dict_find_next1949.i.1, %dict_find_body1928.i ]
  %dict_find_next_result194723662368.i = phi i32 [ -1, %dict_find_body1928.i.preheader.new ], [ %dict_find_next_result1947.i.1, %dict_find_body1928.i ]
  %niter71 = phi i32 [ 0, %dict_find_body1928.i.preheader.new ], [ %niter71.next.1, %dict_find_body1928.i ]
  %dict_find_not_found_yet1934.i = icmp eq i32 %dict_find_next_result194723662368.i, -1
  %112 = sext i32 %dict_find_next194923652369.i to i64
  %dict_key_value_ptr1937.i = getelementptr inbounds double, ptr %dict_key_values_base1886.i, i64 %112
  %dict_key_value1938.i = load double, ptr %dict_key_value_ptr1937.i, align 8
  %dict_key_tag_ptr1941.i = getelementptr inbounds i32, ptr %dict_key_tags_base1889.i, i64 %112
  %dict_key_tag1942.i = load i32, ptr %dict_key_tag_ptr1941.i, align 4
  %value_tag_eq1943.i = icmp eq i32 %dict_key_tag1942.i, 4
  %value_eq1944.i = fcmp oeq double %dict_key_value1938.i, 1.000000e+00
  %runtime_eq1945.i = and i1 %value_eq1944.i, %value_tag_eq1943.i
  %dict_find_should_store1946.i = and i1 %dict_find_not_found_yet1934.i, %runtime_eq1945.i
  %dict_find_next_result1947.i = select i1 %dict_find_should_store1946.i, i32 %dict_find_next194923652369.i, i32 %dict_find_next_result194723662368.i
  %dict_find_next1949.i = or disjoint i32 %dict_find_next194923652369.i, 1
  %dict_find_not_found_yet1934.i.1 = icmp eq i32 %dict_find_next_result1947.i, -1
  %113 = sext i32 %dict_find_next1949.i to i64
  %dict_key_value_ptr1937.i.1 = getelementptr inbounds double, ptr %dict_key_values_base1886.i, i64 %113
  %dict_key_value1938.i.1 = load double, ptr %dict_key_value_ptr1937.i.1, align 8
  %dict_key_tag_ptr1941.i.1 = getelementptr inbounds i32, ptr %dict_key_tags_base1889.i, i64 %113
  %dict_key_tag1942.i.1 = load i32, ptr %dict_key_tag_ptr1941.i.1, align 4
  %value_tag_eq1943.i.1 = icmp eq i32 %dict_key_tag1942.i.1, 4
  %value_eq1944.i.1 = fcmp oeq double %dict_key_value1938.i.1, 1.000000e+00
  %runtime_eq1945.i.1 = and i1 %value_eq1944.i.1, %value_tag_eq1943.i.1
  %dict_find_should_store1946.i.1 = and i1 %dict_find_not_found_yet1934.i.1, %runtime_eq1945.i.1
  %dict_find_next_result1947.i.1 = select i1 %dict_find_should_store1946.i.1, i32 %dict_find_next1949.i, i32 %dict_find_next_result1947.i
  %dict_find_next1949.i.1 = add nuw i32 %dict_find_next194923652369.i, 2
  %niter71.next.1 = add i32 %niter71, 2
  %niter71.ncmp.1.not = icmp eq i32 %niter71.next.1, %unroll_iter70
  br i1 %niter71.ncmp.1.not, label %dict_find_after1929.i.loopexit.unr-lcssa, label %dict_find_body1928.i

dict_find_after1929.i.loopexit.unr-lcssa:         ; preds = %dict_find_body1928.i, %dict_find_body1928.i.preheader
  %dict_find_next_result1947.i.lcssa.ph = phi i32 [ undef, %dict_find_body1928.i.preheader ], [ %dict_find_next_result1947.i.1, %dict_find_body1928.i ]
  %dict_find_next194923652369.i.unr = phi i32 [ 0, %dict_find_body1928.i.preheader ], [ %dict_find_next1949.i.1, %dict_find_body1928.i ]
  %dict_find_next_result194723662368.i.unr = phi i32 [ -1, %dict_find_body1928.i.preheader ], [ %dict_find_next_result1947.i.1, %dict_find_body1928.i ]
  %lcmp.mod68.not = icmp eq i32 %xtraiter67, 0
  br i1 %lcmp.mod68.not, label %dict_find_after1929.i, label %dict_find_body1928.i.epil

dict_find_body1928.i.epil:                        ; preds = %dict_find_after1929.i.loopexit.unr-lcssa
  %dict_find_not_found_yet1934.i.epil = icmp eq i32 %dict_find_next_result194723662368.i.unr, -1
  %114 = sext i32 %dict_find_next194923652369.i.unr to i64
  %dict_key_value_ptr1937.i.epil = getelementptr inbounds double, ptr %dict_key_values_base1886.i, i64 %114
  %dict_key_value1938.i.epil = load double, ptr %dict_key_value_ptr1937.i.epil, align 8
  %dict_key_tag_ptr1941.i.epil = getelementptr inbounds i32, ptr %dict_key_tags_base1889.i, i64 %114
  %dict_key_tag1942.i.epil = load i32, ptr %dict_key_tag_ptr1941.i.epil, align 4
  %value_tag_eq1943.i.epil = icmp eq i32 %dict_key_tag1942.i.epil, 4
  %value_eq1944.i.epil = fcmp oeq double %dict_key_value1938.i.epil, 1.000000e+00
  %runtime_eq1945.i.epil = and i1 %value_eq1944.i.epil, %value_tag_eq1943.i.epil
  %dict_find_should_store1946.i.epil = and i1 %dict_find_not_found_yet1934.i.epil, %runtime_eq1945.i.epil
  %dict_find_next_result1947.i.epil = select i1 %dict_find_should_store1946.i.epil, i32 %dict_find_next194923652369.i.unr, i32 %dict_find_next_result194723662368.i.unr
  br label %dict_find_after1929.i

dict_find_after1929.i:                            ; preds = %dict_find_body1928.i.epil, %dict_find_after1929.i.loopexit.unr-lcssa, %dict_grow_after1868.i
  %dict_find_next_result19472366.lcssa.i = phi i32 [ -1, %dict_grow_after1868.i ], [ %dict_find_next_result1947.i.lcssa.ph, %dict_find_after1929.i.loopexit.unr-lcssa ], [ %dict_find_next_result1947.i.epil, %dict_find_body1928.i.epil ]
  %115 = sext i32 %dict_find_next_result19472366.lcssa.i to i64
  %dict_value_ptr1953.i = getelementptr inbounds double, ptr %dict_values_base1892.i, i64 %115
  %dict_value_tag_ptr1956.i = getelementptr inbounds i32, ptr %dict_value_tags_base1895.i, i64 %115
  %dict_value1957.i = load double, ptr %dict_value_ptr1953.i, align 8
  %dict_value_tag1958.i = load i32, ptr %dict_value_tag_ptr1956.i, align 4
  switch i32 %dict_value_tag1958.i, label %print_number1973.i [
    i32 1, label %print_bool1969.i
    i32 5, label %print_list1971.i
    i32 6, label %print_dict1972.i
    i32 4, label %print_string1970.i
  ]

print_bool1969.i:                                 ; preds = %dict_find_after1929.i
  %bool_true1982.i = fcmp ueq double %dict_value1957.i, 0.000000e+00
  br i1 %bool_true1982.i, label %print_false1984.i, label %print_true1983.i

print_string1970.i:                               ; preds = %dict_find_after1929.i
  %string_id1987.i = fptoui double %dict_value1957.i to i32
  switch i32 %string_id1987.i, label %py_main.exit [
    i32 0, label %print_string_01989.i
    i32 1, label %print_string_11990.i
  ]

print_list1971.i:                                 ; preds = %dict_find_after1929.i
  %putchar2239.i = tail call i32 @putchar(i32 91)
  %list_len_id1994.i = fptoui double %dict_value1957.i to i32
  %116 = sext i32 %list_len_id1994.i to i64
  %list_length_ptr1995.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %116
  %list_len1996.i = load i32, ptr %list_length_ptr1995.i, align 4
  %print_list_keep_going20022374.not.i = icmp eq i32 %list_len1996.i, 0
  br i1 %print_list_keep_going20022374.not.i, label %print_list_after2000.i, label %print_list_body1999.lr.ph.i

print_list_body1999.lr.ph.i:                      ; preds = %print_list1971.i
  %list_value_base_slot2009.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %116
  %list_value_base2010.peel.i = load ptr, ptr %list_value_base_slot2009.i, align 8
  %list_value2015.peel.i = load double, ptr %list_value_base2010.peel.i, align 8
  %print_inline_number_call2017.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value2015.peel.i)
  %print_list_keep_going2002.peel.not.i = icmp eq i32 %list_len1996.i, 1
  br i1 %print_list_keep_going2002.peel.not.i, label %print_list_after2000.i, label %print_list_body1999.i

print_dict1972.i:                                 ; preds = %dict_find_after1929.i
  %putchar2236.i = tail call i32 @putchar(i32 123)
  %dict_len_id2022.i = fptoui double %dict_value1957.i to i32
  %117 = sext i32 %dict_len_id2022.i to i64
  %dict_length_ptr2023.i = getelementptr inbounds [16 x i32], ptr @pyib_dict_lengths, i64 0, i64 %117
  %dict_len2024.i = load i32, ptr %dict_length_ptr2023.i, align 4
  %print_dict_keep_going20312372.not.i = icmp eq i32 %dict_len2024.i, 0
  br i1 %print_dict_keep_going20312372.not.i, label %print_dict_after2029.i, label %print_dict_body2028.lr.ph.i

print_dict_body2028.lr.ph.i:                      ; preds = %print_dict1972.i
  %dict_key_values_slot2037.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_key_values, i64 0, i64 %117
  %dict_values_slot2045.i = getelementptr inbounds [16 x ptr], ptr @pyib_dict_values, i64 0, i64 %117
  %dict_key_values_base2038.peel.i = load ptr, ptr %dict_key_values_slot2037.i, align 8
  %print_dict_key2040.peel.i = load double, ptr %dict_key_values_base2038.peel.i, align 8
  %dict_values_base2046.peel.i = load ptr, ptr %dict_values_slot2045.i, align 8
  %print_dict_value2048.peel.i = load double, ptr %dict_values_base2046.peel.i, align 8
  %print_inline_number_call2053.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key2040.peel.i)
  %print_dict_colon2054.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call2055.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value2048.peel.i)
  %print_dict_keep_going2031.peel.not.i = icmp eq i32 %dict_len2024.i, 1
  br i1 %print_dict_keep_going2031.peel.not.i, label %print_dict_after2029.i, label %print_dict_body2028.i

print_number1973.i:                               ; preds = %dict_find_after1929.i
  %print_number_call2059.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.107, double %dict_value1957.i)
  br label %py_main.exit

print_true1983.i:                                 ; preds = %print_bool1969.i
  %puts2243.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.143)
  br label %py_main.exit

print_false1984.i:                                ; preds = %print_bool1969.i
  %puts2242.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.142)
  br label %py_main.exit

print_string_01989.i:                             ; preds = %print_string1970.i
  %puts2235.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.139)
  br label %py_main.exit

print_string_11990.i:                             ; preds = %print_string1970.i
  %puts2234.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.138)
  br label %py_main.exit

print_list_body1999.i:                            ; preds = %print_list_body1999.lr.ph.i, %print_list_body1999.i
  %storemerge22402375.i = phi i32 [ %print_list_next2019.i, %print_list_body1999.i ], [ 1, %print_list_body1999.lr.ph.i ]
  %print_list_comma_call2007.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %list_value_base2010.i = load ptr, ptr %list_value_base_slot2009.i, align 8
  %118 = sext i32 %storemerge22402375.i to i64
  %list_value_ptr2011.i = getelementptr inbounds double, ptr %list_value_base2010.i, i64 %118
  %list_value2015.i = load double, ptr %list_value_ptr2011.i, align 8
  %print_inline_number_call2017.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %list_value2015.i)
  %print_list_next2019.i = add nuw i32 %storemerge22402375.i, 1
  %print_list_keep_going2002.i = icmp ult i32 %print_list_next2019.i, %list_len1996.i
  br i1 %print_list_keep_going2002.i, label %print_list_body1999.i, label %print_list_after2000.i, !llvm.loop !12

print_list_after2000.i:                           ; preds = %print_list_body1999.i, %print_list_body1999.lr.ph.i, %print_list1971.i
  %puts2241.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.141)
  br label %py_main.exit

print_dict_body2028.i:                            ; preds = %print_dict_body2028.lr.ph.i, %print_dict_body2028.i
  %storemerge22372373.i = phi i32 [ %print_dict_next2057.i, %print_dict_body2028.i ], [ 1, %print_dict_body2028.lr.ph.i ]
  %print_dict_comma_call2036.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_comma.102)
  %dict_key_values_base2038.i = load ptr, ptr %dict_key_values_slot2037.i, align 8
  %119 = sext i32 %storemerge22372373.i to i64
  %dict_key_value_ptr2039.i = getelementptr inbounds double, ptr %dict_key_values_base2038.i, i64 %119
  %print_dict_key2040.i = load double, ptr %dict_key_value_ptr2039.i, align 8
  %dict_values_base2046.i = load ptr, ptr %dict_values_slot2045.i, align 8
  %dict_value_ptr2047.i = getelementptr inbounds double, ptr %dict_values_base2046.i, i64 %119
  %print_dict_value2048.i = load double, ptr %dict_value_ptr2047.i, align 8
  %print_inline_number_call2053.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_key2040.i)
  %print_dict_colon2054.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @dict_colon.104)
  %print_inline_number_call2055.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.105, double %print_dict_value2048.i)
  %print_dict_next2057.i = add nuw i32 %storemerge22372373.i, 1
  %print_dict_keep_going2031.i = icmp ult i32 %print_dict_next2057.i, %dict_len2024.i
  br i1 %print_dict_keep_going2031.i, label %print_dict_body2028.i, label %print_dict_after2029.i, !llvm.loop !13

print_dict_after2029.i:                           ; preds = %print_dict_body2028.i, %print_dict_body2028.lr.ph.i, %print_dict1972.i
  %puts2238.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.140)
  br label %py_main.exit

py_main.exit:                                     ; preds = %print_string1970.i, %print_number1973.i, %print_true1983.i, %print_false1984.i, %print_string_01989.i, %print_string_11990.i, %print_list_after2000.i, %print_dict_after2029.i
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
