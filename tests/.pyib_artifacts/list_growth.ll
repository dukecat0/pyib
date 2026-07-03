; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_tag_ptrs = internal unnamed_addr global [16 x ptr] zeroinitializer
@pyib_list_lengths = internal unnamed_addr global [16 x i32] zeroinitializer
@pyib_list_capacities = internal unnamed_addr global [16 x i32] zeroinitializer
@pyib_next_list_id = internal unnamed_addr global i32 0
@list_comma.45 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.46 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.67 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.79 = private unnamed_addr constant [2 x i8] c"}\00", align 1
@str.80 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.81 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.82 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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
  br label %for22_yield.i

b64.i:                                            ; preds = %list_grow_after.i
  %len_f64.i = uitofp i32 %list_len_inc.i to double
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double %len_f64.i)
  %list_value_base167.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_tag_base170.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_value172.i = load double, ptr %list_value_base167.i, align 8
  %list_tag173.i = load i32, ptr %list_tag_base170.i, align 4
  switch i32 %list_tag173.i, label %print_number188.i [
    i32 1, label %print_bool184.i
    i32 5, label %print_list186.i
    i32 6, label %print_dict187.i
    i32 4, label %print_after189.i
  ]

for22_yield.i:                                    ; preds = %list_grow_after.i, %entry
  %iter22_current.0928.int.i = phi i32 [ 0, %entry ], [ %iter_next.int.i, %list_grow_after.i ]
  %indvar.conv.i = sitofp i32 %iter22_current.0928.int.i to double
  %iter_next.int.i = add nuw nsw i32 %iter22_current.0928.int.i, 1
  %list_len.i = load i32, ptr %list_length_ptr.i, align 4
  %list_capacity.i = load i32, ptr %list_capacity_ptr.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %for22_yield.i
  %list_capacity_doubled.i = shl i32 %list_capacity.i, 1
  %list_required_capacity.i = add i32 %list_len.i, 1
  %list_new_capacity.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i, i32 %list_required_capacity.i)
  %list_value_bytes.i = shl i32 %list_new_capacity.i, 3
  %list_tag_bytes.i = shl i32 %list_new_capacity.i, 2
  %old_list_values.i = load ptr, ptr %list_value_base_slot.i, align 8
  %old_list_tags.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %new_list_values.i = tail call ptr @realloc(ptr %old_list_values.i, i32 %list_value_bytes.i)
  %new_list_tags.i = tail call ptr @realloc(ptr %old_list_tags.i, i32 %list_tag_bytes.i)
  store ptr %new_list_values.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity.i, ptr %list_capacity_ptr.i, align 4
  br label %list_grow_after.i

list_grow_after.i:                                ; preds = %list_grow.i, %for22_yield.i
  %list_value_base.i = load ptr, ptr %list_value_base_slot.i, align 8
  %1 = sext i32 %list_len.i to i64
  %list_value_ptr.i = getelementptr inbounds double, ptr %list_value_base.i, i64 %1
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr.i = getelementptr inbounds i32, ptr %list_tag_base.i, i64 %1
  store double %indvar.conv.i, ptr %list_value_ptr.i, align 8
  store i32 0, ptr %list_tag_ptr.i, align 4
  %list_len_inc.i = add i32 %list_len.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr.i, align 4
  %iter_has_next.i = icmp ult i32 %iter22_current.0928.int.i, 44
  br i1 %iter_has_next.i, label %for22_yield.i, label %b64.i

print_bool184.i:                                  ; preds = %b64.i
  %bool_true197.i = fcmp ueq double %list_value172.i, 0.000000e+00
  br i1 %bool_true197.i, label %print_false199.i, label %print_true198.i

print_list186.i:                                  ; preds = %b64.i
  %putchar900.i = tail call i32 @putchar(i32 91)
  %list_len_id205.i = fptoui double %list_value172.i to i32
  %2 = sext i32 %list_len_id205.i to i64
  %list_length_ptr206.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %2
  %list_len207.i = load i32, ptr %list_length_ptr206.i, align 4
  %print_list_keep_going213929.not.i = icmp eq i32 %list_len207.i, 0
  br i1 %print_list_keep_going213929.not.i, label %print_list_after211.i, label %print_list_body210.lr.ph.i

print_list_body210.lr.ph.i:                       ; preds = %print_list186.i
  %list_value_base_slot220.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %2
  %list_value_base221.peel.i = load ptr, ptr %list_value_base_slot220.i, align 8
  %list_value226.peel.i = load double, ptr %list_value_base221.peel.i, align 8
  %print_inline_number_call228.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value226.peel.i)
  %print_list_keep_going213.peel.not.i = icmp eq i32 %list_len207.i, 1
  br i1 %print_list_keep_going213.peel.not.i, label %print_list_after211.i, label %print_list_body210.i

print_dict187.i:                                  ; preds = %b64.i
  %putchar.i = tail call i32 @putchar(i32 123)
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.79)
  br label %print_after189.i

print_number188.i:                                ; preds = %b64.i
  %print_number_call270.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double %list_value172.i)
  br label %print_after189.i

print_after189.i:                                 ; preds = %print_list_after211.i, %print_false199.i, %print_true198.i, %print_number188.i, %print_dict187.i, %b64.i
  %list_value_base306.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr307.i = getelementptr inbounds double, ptr %list_value_base306.i, i64 31
  %list_tag_base309.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr310.i = getelementptr inbounds i32, ptr %list_tag_base309.i, i64 31
  %list_value311.i = load double, ptr %list_value_ptr307.i, align 8
  %list_tag312.i = load i32, ptr %list_tag_ptr310.i, align 4
  switch i32 %list_tag312.i, label %print_number327.i [
    i32 1, label %print_bool323.i
    i32 5, label %print_list325.i
    i32 6, label %print_dict326.i
    i32 4, label %print_after328.i
  ]

print_true198.i:                                  ; preds = %print_bool184.i
  %puts903.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.82)
  br label %print_after189.i

print_false199.i:                                 ; preds = %print_bool184.i
  %puts902.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.81)
  br label %print_after189.i

print_list_body210.i:                             ; preds = %print_list_body210.lr.ph.i, %print_list_body210.i
  %storemerge930.i = phi i32 [ %print_list_next230.i, %print_list_body210.i ], [ 1, %print_list_body210.lr.ph.i ]
  %print_list_comma_call218.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_base221.i = load ptr, ptr %list_value_base_slot220.i, align 8
  %3 = sext i32 %storemerge930.i to i64
  %list_value_ptr222.i = getelementptr inbounds double, ptr %list_value_base221.i, i64 %3
  %list_value226.i = load double, ptr %list_value_ptr222.i, align 8
  %print_inline_number_call228.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value226.i)
  %print_list_next230.i = add nuw i32 %storemerge930.i, 1
  %print_list_keep_going213.i = icmp ult i32 %print_list_next230.i, %list_len207.i
  br i1 %print_list_keep_going213.i, label %print_list_body210.i, label %print_list_after211.i, !llvm.loop !0

print_list_after211.i:                            ; preds = %print_list_body210.i, %print_list_body210.lr.ph.i, %print_list186.i
  %puts901.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.80)
  br label %print_after189.i

print_bool323.i:                                  ; preds = %print_after189.i
  %bool_true336.i = fcmp ueq double %list_value311.i, 0.000000e+00
  br i1 %bool_true336.i, label %print_false338.i, label %print_true337.i

print_list325.i:                                  ; preds = %print_after189.i
  %putchar907.i = tail call i32 @putchar(i32 91)
  %list_len_id344.i = fptoui double %list_value311.i to i32
  %4 = sext i32 %list_len_id344.i to i64
  %list_length_ptr345.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %4
  %list_len346.i = load i32, ptr %list_length_ptr345.i, align 4
  %print_list_keep_going352931.not.i = icmp eq i32 %list_len346.i, 0
  br i1 %print_list_keep_going352931.not.i, label %print_list_after350.i, label %print_list_body349.lr.ph.i

print_list_body349.lr.ph.i:                       ; preds = %print_list325.i
  %list_value_base_slot359.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %4
  %list_value_base360.peel.i = load ptr, ptr %list_value_base_slot359.i, align 8
  %list_value365.peel.i = load double, ptr %list_value_base360.peel.i, align 8
  %print_inline_number_call367.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value365.peel.i)
  %print_list_keep_going352.peel.not.i = icmp eq i32 %list_len346.i, 1
  br i1 %print_list_keep_going352.peel.not.i, label %print_list_after350.i, label %print_list_body349.i

print_dict326.i:                                  ; preds = %print_after189.i
  %putchar904.i = tail call i32 @putchar(i32 123)
  %puts906.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.79)
  br label %print_after328.i

print_number327.i:                                ; preds = %print_after189.i
  %print_number_call409.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double %list_value311.i)
  br label %print_after328.i

print_after328.i:                                 ; preds = %print_list_after350.i, %print_false338.i, %print_true337.i, %print_number327.i, %print_dict326.i, %print_after189.i
  %list_value_base445.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr446.i = getelementptr inbounds double, ptr %list_value_base445.i, i64 32
  %list_tag_base448.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr449.i = getelementptr inbounds i32, ptr %list_tag_base448.i, i64 32
  %list_value450.i = load double, ptr %list_value_ptr446.i, align 8
  %list_tag451.i = load i32, ptr %list_tag_ptr449.i, align 4
  switch i32 %list_tag451.i, label %print_number466.i [
    i32 1, label %print_bool462.i
    i32 5, label %print_list464.i
    i32 6, label %print_dict465.i
    i32 4, label %print_after467.i
  ]

print_true337.i:                                  ; preds = %print_bool323.i
  %puts911.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.82)
  br label %print_after328.i

print_false338.i:                                 ; preds = %print_bool323.i
  %puts910.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.81)
  br label %print_after328.i

print_list_body349.i:                             ; preds = %print_list_body349.lr.ph.i, %print_list_body349.i
  %storemerge908932.i = phi i32 [ %print_list_next369.i, %print_list_body349.i ], [ 1, %print_list_body349.lr.ph.i ]
  %print_list_comma_call357.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_base360.i = load ptr, ptr %list_value_base_slot359.i, align 8
  %5 = sext i32 %storemerge908932.i to i64
  %list_value_ptr361.i = getelementptr inbounds double, ptr %list_value_base360.i, i64 %5
  %list_value365.i = load double, ptr %list_value_ptr361.i, align 8
  %print_inline_number_call367.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value365.i)
  %print_list_next369.i = add nuw i32 %storemerge908932.i, 1
  %print_list_keep_going352.i = icmp ult i32 %print_list_next369.i, %list_len346.i
  br i1 %print_list_keep_going352.i, label %print_list_body349.i, label %print_list_after350.i, !llvm.loop !2

print_list_after350.i:                            ; preds = %print_list_body349.i, %print_list_body349.lr.ph.i, %print_list325.i
  %puts909.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.80)
  br label %print_after328.i

print_bool462.i:                                  ; preds = %print_after328.i
  %bool_true475.i = fcmp ueq double %list_value450.i, 0.000000e+00
  br i1 %bool_true475.i, label %print_false477.i, label %print_true476.i

print_list464.i:                                  ; preds = %print_after328.i
  %putchar915.i = tail call i32 @putchar(i32 91)
  %list_len_id483.i = fptoui double %list_value450.i to i32
  %6 = sext i32 %list_len_id483.i to i64
  %list_length_ptr484.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %6
  %list_len485.i = load i32, ptr %list_length_ptr484.i, align 4
  %print_list_keep_going491933.not.i = icmp eq i32 %list_len485.i, 0
  br i1 %print_list_keep_going491933.not.i, label %print_list_after489.i, label %print_list_body488.lr.ph.i

print_list_body488.lr.ph.i:                       ; preds = %print_list464.i
  %list_value_base_slot498.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %6
  %list_value_base499.peel.i = load ptr, ptr %list_value_base_slot498.i, align 8
  %list_value504.peel.i = load double, ptr %list_value_base499.peel.i, align 8
  %print_inline_number_call506.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value504.peel.i)
  %print_list_keep_going491.peel.not.i = icmp eq i32 %list_len485.i, 1
  br i1 %print_list_keep_going491.peel.not.i, label %print_list_after489.i, label %print_list_body488.i

print_dict465.i:                                  ; preds = %print_after328.i
  %putchar912.i = tail call i32 @putchar(i32 123)
  %puts914.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.79)
  br label %print_after467.i

print_number466.i:                                ; preds = %print_after328.i
  %print_number_call548.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double %list_value450.i)
  br label %print_after467.i

print_after467.i:                                 ; preds = %print_list_after489.i, %print_false477.i, %print_true476.i, %print_number466.i, %print_dict465.i, %print_after328.i
  %list_value_base584.i = load ptr, ptr %list_value_base_slot.i, align 8
  %list_value_ptr585.i = getelementptr inbounds double, ptr %list_value_base584.i, i64 44
  %list_tag_base587.i = load ptr, ptr %list_tag_base_slot.i, align 8
  %list_tag_ptr588.i = getelementptr inbounds i32, ptr %list_tag_base587.i, i64 44
  %list_value589.i = load double, ptr %list_value_ptr585.i, align 8
  %list_tag590.i = load i32, ptr %list_tag_ptr588.i, align 4
  switch i32 %list_tag590.i, label %print_number605.i [
    i32 1, label %print_bool601.i
    i32 5, label %print_list603.i
    i32 6, label %print_dict604.i
    i32 4, label %print_after606.i
  ]

print_true476.i:                                  ; preds = %print_bool462.i
  %puts919.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.82)
  br label %print_after467.i

print_false477.i:                                 ; preds = %print_bool462.i
  %puts918.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.81)
  br label %print_after467.i

print_list_body488.i:                             ; preds = %print_list_body488.lr.ph.i, %print_list_body488.i
  %storemerge916934.i = phi i32 [ %print_list_next508.i, %print_list_body488.i ], [ 1, %print_list_body488.lr.ph.i ]
  %print_list_comma_call496.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_base499.i = load ptr, ptr %list_value_base_slot498.i, align 8
  %7 = sext i32 %storemerge916934.i to i64
  %list_value_ptr500.i = getelementptr inbounds double, ptr %list_value_base499.i, i64 %7
  %list_value504.i = load double, ptr %list_value_ptr500.i, align 8
  %print_inline_number_call506.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value504.i)
  %print_list_next508.i = add nuw i32 %storemerge916934.i, 1
  %print_list_keep_going491.i = icmp ult i32 %print_list_next508.i, %list_len485.i
  br i1 %print_list_keep_going491.i, label %print_list_body488.i, label %print_list_after489.i, !llvm.loop !3

print_list_after489.i:                            ; preds = %print_list_body488.i, %print_list_body488.lr.ph.i, %print_list464.i
  %puts917.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.80)
  br label %print_after467.i

print_bool601.i:                                  ; preds = %print_after467.i
  %bool_true614.i = fcmp ueq double %list_value589.i, 0.000000e+00
  br i1 %bool_true614.i, label %print_false616.i, label %print_true615.i

print_list603.i:                                  ; preds = %print_after467.i
  %putchar923.i = tail call i32 @putchar(i32 91)
  %list_len_id622.i = fptoui double %list_value589.i to i32
  %8 = sext i32 %list_len_id622.i to i64
  %list_length_ptr623.i = getelementptr inbounds [16 x i32], ptr @pyib_list_lengths, i64 0, i64 %8
  %list_len624.i = load i32, ptr %list_length_ptr623.i, align 4
  %print_list_keep_going630935.not.i = icmp eq i32 %list_len624.i, 0
  br i1 %print_list_keep_going630935.not.i, label %print_list_after628.i, label %print_list_body627.lr.ph.i

print_list_body627.lr.ph.i:                       ; preds = %print_list603.i
  %list_value_base_slot637.i = getelementptr inbounds [16 x ptr], ptr @pyib_list_value_ptrs, i64 0, i64 %8
  %list_value_base638.peel.i = load ptr, ptr %list_value_base_slot637.i, align 8
  %list_value643.peel.i = load double, ptr %list_value_base638.peel.i, align 8
  %print_inline_number_call645.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value643.peel.i)
  %print_list_keep_going630.peel.not.i = icmp eq i32 %list_len624.i, 1
  br i1 %print_list_keep_going630.peel.not.i, label %print_list_after628.i, label %print_list_body627.i

print_dict604.i:                                  ; preds = %print_after467.i
  %putchar920.i = tail call i32 @putchar(i32 123)
  %puts922.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.79)
  br label %print_after606.i

print_number605.i:                                ; preds = %print_after467.i
  %print_number_call687.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double %list_value589.i)
  br label %print_after606.i

print_after606.i:                                 ; preds = %print_list_after628.i, %print_false616.i, %print_true615.i, %print_number605.i, %print_dict604.i, %print_after467.i
  %list_len712.i = load i32, ptr %list_length_ptr.i, align 4
  %list_sum_keep_going939.not.i = icmp eq i32 %list_len712.i, 0
  br i1 %list_sum_keep_going939.not.i, label %py_main.exit, label %list_sum_body.lr.ph.i

list_sum_body.lr.ph.i:                            ; preds = %print_after606.i
  %list_value_base716.i = load ptr, ptr %list_value_base_slot.i, align 8
  %xtraiter = and i32 %list_len712.i, 3
  %9 = icmp ult i32 %list_len712.i, 4
  br i1 %9, label %py_main.exit.loopexit.unr-lcssa, label %list_sum_body.lr.ph.i.new

list_sum_body.lr.ph.i.new:                        ; preds = %list_sum_body.lr.ph.i
  %unroll_iter = and i32 %list_len712.i, -4
  br label %list_sum_body.i

print_true615.i:                                  ; preds = %print_bool601.i
  %puts927.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.82)
  br label %print_after606.i

print_false616.i:                                 ; preds = %print_bool601.i
  %puts926.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.81)
  br label %print_after606.i

print_list_body627.i:                             ; preds = %print_list_body627.lr.ph.i, %print_list_body627.i
  %storemerge924936.i = phi i32 [ %print_list_next647.i, %print_list_body627.i ], [ 1, %print_list_body627.lr.ph.i ]
  %print_list_comma_call635.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.45)
  %list_value_base638.i = load ptr, ptr %list_value_base_slot637.i, align 8
  %10 = sext i32 %storemerge924936.i to i64
  %list_value_ptr639.i = getelementptr inbounds double, ptr %list_value_base638.i, i64 %10
  %list_value643.i = load double, ptr %list_value_ptr639.i, align 8
  %print_inline_number_call645.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.46, double %list_value643.i)
  %print_list_next647.i = add nuw i32 %storemerge924936.i, 1
  %print_list_keep_going630.i = icmp ult i32 %print_list_next647.i, %list_len624.i
  br i1 %print_list_keep_going630.i, label %print_list_body627.i, label %print_list_after628.i, !llvm.loop !4

print_list_after628.i:                            ; preds = %print_list_body627.i, %print_list_body627.lr.ph.i, %print_list603.i
  %puts925.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.80)
  br label %print_after606.i

list_sum_body.i:                                  ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i.new
  %list_sum_next724937941.i = phi i32 [ 0, %list_sum_body.lr.ph.i.new ], [ %list_sum_next724.i.3, %list_sum_body.i ]
  %list_sum_next938940.i = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i.new ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %niter = phi i32 [ 0, %list_sum_body.lr.ph.i.new ], [ %niter.next.3, %list_sum_body.i ]
  %11 = sext i32 %list_sum_next724937941.i to i64
  %list_value_ptr717.i = getelementptr inbounds double, ptr %list_value_base716.i, i64 %11
  %list_value721.i = load double, ptr %list_value_ptr717.i, align 8
  %list_sum_next.i = fadd double %list_sum_next938940.i, %list_value721.i
  %list_sum_next724.i = or disjoint i32 %list_sum_next724937941.i, 1
  %12 = sext i32 %list_sum_next724.i to i64
  %list_value_ptr717.i.1 = getelementptr inbounds double, ptr %list_value_base716.i, i64 %12
  %list_value721.i.1 = load double, ptr %list_value_ptr717.i.1, align 8
  %list_sum_next.i.1 = fadd double %list_sum_next.i, %list_value721.i.1
  %list_sum_next724.i.1 = or disjoint i32 %list_sum_next724937941.i, 2
  %13 = sext i32 %list_sum_next724.i.1 to i64
  %list_value_ptr717.i.2 = getelementptr inbounds double, ptr %list_value_base716.i, i64 %13
  %list_value721.i.2 = load double, ptr %list_value_ptr717.i.2, align 8
  %list_sum_next.i.2 = fadd double %list_sum_next.i.1, %list_value721.i.2
  %list_sum_next724.i.2 = or disjoint i32 %list_sum_next724937941.i, 3
  %14 = sext i32 %list_sum_next724.i.2 to i64
  %list_value_ptr717.i.3 = getelementptr inbounds double, ptr %list_value_base716.i, i64 %14
  %list_value721.i.3 = load double, ptr %list_value_ptr717.i.3, align 8
  %list_sum_next.i.3 = fadd double %list_sum_next.i.2, %list_value721.i.3
  %list_sum_next724.i.3 = add nuw i32 %list_sum_next724937941.i, 4
  %niter.next.3 = add i32 %niter, 4
  %niter.ncmp.3.not = icmp eq i32 %niter.next.3, %unroll_iter
  br i1 %niter.ncmp.3.not, label %py_main.exit.loopexit.unr-lcssa, label %list_sum_body.i

py_main.exit.loopexit.unr-lcssa:                  ; preds = %list_sum_body.i, %list_sum_body.lr.ph.i
  %list_sum_next.i.lcssa.ph = phi double [ undef, %list_sum_body.lr.ph.i ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %list_sum_next724937941.i.unr = phi i32 [ 0, %list_sum_body.lr.ph.i ], [ %list_sum_next724.i.3, %list_sum_body.i ]
  %list_sum_next938940.i.unr = phi double [ 0.000000e+00, %list_sum_body.lr.ph.i ], [ %list_sum_next.i.3, %list_sum_body.i ]
  %lcmp.mod.not = icmp eq i32 %xtraiter, 0
  br i1 %lcmp.mod.not, label %py_main.exit, label %list_sum_body.i.epil

list_sum_body.i.epil:                             ; preds = %py_main.exit.loopexit.unr-lcssa, %list_sum_body.i.epil
  %list_sum_next724937941.i.epil = phi i32 [ %list_sum_next724.i.epil, %list_sum_body.i.epil ], [ %list_sum_next724937941.i.unr, %py_main.exit.loopexit.unr-lcssa ]
  %list_sum_next938940.i.epil = phi double [ %list_sum_next.i.epil, %list_sum_body.i.epil ], [ %list_sum_next938940.i.unr, %py_main.exit.loopexit.unr-lcssa ]
  %epil.iter = phi i32 [ %epil.iter.next, %list_sum_body.i.epil ], [ 0, %py_main.exit.loopexit.unr-lcssa ]
  %15 = sext i32 %list_sum_next724937941.i.epil to i64
  %list_value_ptr717.i.epil = getelementptr inbounds double, ptr %list_value_base716.i, i64 %15
  %list_value721.i.epil = load double, ptr %list_value_ptr717.i.epil, align 8
  %list_sum_next.i.epil = fadd double %list_sum_next938940.i.epil, %list_value721.i.epil
  %list_sum_next724.i.epil = add nuw i32 %list_sum_next724937941.i.epil, 1
  %epil.iter.next = add i32 %epil.iter, 1
  %epil.iter.cmp.not = icmp eq i32 %epil.iter.next, %xtraiter
  br i1 %epil.iter.cmp.not, label %py_main.exit, label %list_sum_body.i.epil, !llvm.loop !5

py_main.exit:                                     ; preds = %py_main.exit.loopexit.unr-lcssa, %list_sum_body.i.epil, %print_after606.i
  %list_sum_next938.lcssa.i = phi double [ 0.000000e+00, %print_after606.i ], [ %list_sum_next.i.lcssa.ph, %py_main.exit.loopexit.unr-lcssa ], [ %list_sum_next.i.epil, %list_sum_body.i.epil ]
  %print_number_call821.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.67, double %list_sum_next938.lcssa.i)
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #1

attributes #0 = { nofree nounwind }
attributes #1 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.peeled.count", i32 1}
!2 = distinct !{!2, !1}
!3 = distinct !{!3, !1}
!4 = distinct !{!4, !1}
!5 = distinct !{!5, !6}
!6 = !{!"llvm.loop.unroll.disable"}
