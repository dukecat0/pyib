; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global ptr null
@pyib_list_tag_ptrs = internal unnamed_addr global ptr null
@pyib_list_lengths = internal unnamed_addr global ptr null
@pyib_list_capacities = internal unnamed_addr global ptr null
@pyib_next_list_id = internal unnamed_addr global i32 0
@pyib_list_table_capacity = internal unnamed_addr global i32 0
@pyib_exc_type = internal unnamed_addr global i32 0
@pyib_exc_current = internal unnamed_addr global i32 0
@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@fmt_print.206 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str_data_0 = private unnamed_addr constant [4 x i8] c"end\00", align 1
@str_data_1 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_data_2 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@pyib_msg_Exception_ = internal constant [10 x i8] c"Exception\0A"
@pyib_msg_ZeroDivisionError_ = internal constant [18 x i8] c"ZeroDivisionError\0A"

; Function Attrs: mustprogress nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.floor.f64(double) #0

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #1

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

declare void @exit(i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %string_ptrs_alloc = tail call ptr @malloc(i32 24)
  %string_lengths_alloc = tail call ptr @malloc(i32 12)
  store ptr %string_ptrs_alloc, ptr @pyib_string_ptrs, align 8
  store ptr %string_lengths_alloc, ptr @pyib_string_lengths, align 8
  store ptr @str_data_0, ptr %string_ptrs_alloc, align 8
  store i32 3, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str_data_1, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 4, ptr %string_init_len_slot2, align 4
  %string_init_ptr_slot3 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 2
  store ptr @str_data_2, ptr %string_init_ptr_slot3, align 8
  %string_init_len_slot4 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 2
  store i32 5, ptr %string_init_len_slot4, align 4
  %exc_before_div.i.i = load i32, ptr @pyib_exc_type, align 4
  %exc_raised.not.i.i = icmp eq i32 %exc_before_div.i.i, 0
  br i1 %exc_raised.not.i.i, label %exc_cont.i.i, label %exc_pad_44.i.i

exc_pad_44.i.i:                                   ; preds = %entry
  store i32 %exc_before_div.i.i, ptr @pyib_exc_current, align 4
  store i32 0, ptr @pyib_exc_type, align 4
  %print_number_call242.i.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.206, double 1.000000e+00)
  %reraise_code.i.i = load i32, ptr @pyib_exc_current, align 4
  store i32 %reraise_code.i.i, ptr @pyib_exc_type, align 4
  br label %py_fn_guarded.exit.i

exc_cont.i.i:                                     ; preds = %entry
  %print_number_call.i.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.206, double 1.000000e+00)
  br label %py_fn_guarded.exit.i

py_fn_guarded.exit.i:                             ; preds = %exc_cont.i.i, %exc_pad_44.i.i
  %common.ret.op.i.i = phi double [ 0.000000e+00, %exc_pad_44.i.i ], [ 5.000000e+00, %exc_cont.i.i ]
  %exc_check.i = load i32, ptr @pyib_exc_type, align 4
  %exc_raised.not.i = icmp eq i32 %exc_check.i, 0
  br i1 %exc_raised.not.i, label %print_number.i, label %exc_pad_92.i

b100.i:                                           ; preds = %exc_pad_92.i
  %print_number_call452.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.206, double 2.000000e+00)
  store i32 0, ptr @pyib_exc_type, align 4
  br label %b136.i

b128.i:                                           ; preds = %exc_pad_92.i
  store i32 %exc_pad_code2583.i, ptr @pyib_exc_type, align 4
  store i32 %exc_pad_code2583.i, ptr @pyib_exc_current, align 4
  store i32 %exc_pad_code2583.i, ptr @pyib_exc_type, align 4
  br label %py_main.exit

b136.i:                                           ; preds = %print_number109.i, %b100.i
  %list_id.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i = add i32 %list_id.i, 1
  store i32 %next_list_id.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not.i = icmp ult i32 %list_id.i, %list_table_capacity.i
  br i1 %list_table_needs_growth.not.i, label %list_table_grow_after.i, label %list_table_grow.i

b188.i:                                           ; preds = %exc_pad_180.i
  %print_number_call1069.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.206, double 3.000000e+00)
  store i32 0, ptr @pyib_exc_type, align 4
  br label %b140.backedge.i

b216.i:                                           ; preds = %exc_pad_180.i
  store i32 %exc_after_div.i, ptr @pyib_exc_type, align 4
  store i32 %exc_after_div.i, ptr @pyib_exc_current, align 4
  store i32 %exc_after_div.i, ptr @pyib_exc_type, align 4
  br label %py_main.exit

b224.i:                                           ; preds = %b140.backedge.i, %list_grow_after584.i
  store i32 2, ptr @pyib_exc_type, align 4
  store i32 2, ptr @pyib_exc_current, align 4
  store i32 2, ptr @pyib_exc_type, align 4
  store i32 2, ptr @pyib_exc_current, align 4
  store i32 2, ptr @pyib_exc_type, align 4
  store i32 2, ptr @pyib_exc_current, align 4
  store i32 0, ptr @pyib_exc_type, align 4
  %print_number_call1657.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.206, double 5.000000e+00)
  store i32 0, ptr @pyib_exc_type, align 4
  %list_id1726.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id1727.i = add i32 %list_id1726.i, 1
  store i32 %next_list_id1727.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity1728.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth1729.not.i = icmp ult i32 %list_id1726.i, %list_table_capacity1728.i
  br i1 %list_table_needs_growth1729.not.i, label %list_table_grow_after1731.i, label %list_table_grow1730.i

b386.i:                                           ; preds = %exc_pad_362.i
  store i32 %exc_after_div2067.i, ptr @pyib_exc_type, align 4
  store i32 %exc_after_div2067.i, ptr @pyib_exc_current, align 4
  store i32 %exc_after_div2067.i, ptr @pyib_exc_type, align 4
  br label %py_main.exit

b338.b394_crit_edge.i:                            ; preds = %b338.backedge.i
  store i32 %14, ptr @pyib_exc_type, align 4
  br label %b394.i

b394.i:                                           ; preds = %list_grow_after1941.i, %b338.b394_crit_edge.i
  %total_ptr.0.lcssa.i = phi double [ %fadd.i, %b338.b394_crit_edge.i ], [ 0.000000e+00, %list_grow_after1941.i ]
  %print_number_call2398.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.206, double %total_ptr.0.lcssa.i)
  %string_ptrs_base2444.i = load ptr, ptr @pyib_string_ptrs, align 8
  %string_ptr2446.i = load ptr, ptr %string_ptrs_base2444.i, align 8
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr2446.i)
  br label %py_main.exit

exc_pad_92.i:                                     ; preds = %print_number.i, %py_fn_guarded.exit.i
  %exc_pad_code2583.i = load i32, ptr @pyib_exc_type, align 4
  store i32 %exc_pad_code2583.i, ptr @pyib_exc_current, align 4
  store i32 0, ptr @pyib_exc_type, align 4
  %exc_eq_cls.i = icmp eq i32 %exc_pad_code2583.i, 2
  br i1 %exc_eq_cls.i, label %b100.i, label %b128.i

exc_pad_180.i:                                    ; preds = %for140_yield.i
  store i32 %exc_after_div.i, ptr @pyib_exc_current, align 4
  store i32 0, ptr @pyib_exc_type, align 4
  %exc_eq_cls884.i = icmp eq i32 %exc_after_div.i, 2
  br i1 %exc_eq_cls884.i, label %b188.i, label %b216.i

exc_pad_362.i:                                    ; preds = %for338_yield.i
  store i32 %exc_after_div2067.i, ptr @pyib_exc_current, align 4
  %exc_eq_cls2130.i = icmp eq i32 %exc_after_div2067.i, 2
  br i1 %exc_eq_cls2130.i, label %b338.backedge.i, label %b386.i

print_number.i:                                   ; preds = %py_fn_guarded.exit.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.206, double %common.ret.op.i.i)
  store i32 2, ptr @pyib_exc_type, align 4
  store i32 2, ptr @pyib_exc_current, align 4
  store i32 0, ptr @pyib_exc_type, align 4
  %print_number_call242.i2860.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.206, double 1.000000e+00)
  %reraise_code.i2861.i = load i32, ptr @pyib_exc_current, align 4
  store i32 %reraise_code.i2861.i, ptr @pyib_exc_type, align 4
  %exc_raised95.not.i = icmp eq i32 %reraise_code.i2861.i, 0
  br i1 %exc_raised95.not.i, label %print_number109.i, label %exc_pad_92.i

print_number109.i:                                ; preds = %print_number.i
  %print_number_call242.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.206, double 0.000000e+00)
  br label %b136.i

list_table_grow.i:                                ; preds = %b136.i
  %list_table_is_empty.i = icmp eq i32 %list_table_capacity.i, 0
  %list_table_doubled.i = shl i32 %list_table_capacity.i, 1
  %list_table_new_capacity.i = select i1 %list_table_is_empty.i, i32 256, i32 %list_table_doubled.i
  %list_table_ptr_bytes.i = shl i32 %list_table_new_capacity.i, 3
  %list_table_i32_bytes.i = shl i32 %list_table_new_capacity.i, 2
  %list_table_old.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new.i = tail call ptr @realloc(ptr %list_table_old.i, i32 %list_table_ptr_bytes.i)
  store ptr %list_table_new.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old510.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new511.i = tail call ptr @realloc(ptr %list_table_old510.i, i32 %list_table_ptr_bytes.i)
  store ptr %list_table_new511.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old512.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new513.i = tail call ptr @realloc(ptr %list_table_old512.i, i32 %list_table_i32_bytes.i)
  store ptr %list_table_new513.i, ptr @pyib_list_lengths, align 8
  %list_table_old514.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new515.i = tail call ptr @realloc(ptr %list_table_old514.i, i32 %list_table_i32_bytes.i)
  store ptr %list_table_new515.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after.i

list_table_grow_after.i:                          ; preds = %list_table_grow.i, %b136.i
  %list_length_ptr_base516.i = load ptr, ptr @pyib_list_lengths, align 8
  %0 = sext i32 %list_id.i to i64
  %list_length_ptr517.i = getelementptr inbounds i32, ptr %list_length_ptr_base516.i, i64 %0
  store i32 0, ptr %list_length_ptr517.i, align 4
  %list_capacity_ptr_base.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base.i, i64 %0
  store i32 8, ptr %list_capacity_ptr.i, align 4
  %list_values_alloc.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base518.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot519.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base518.i, i64 %0
  %list_tag_base_slot_base520.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot521.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base520.i, i64 %0
  store ptr %list_values_alloc.i, ptr %list_value_base_slot519.i, align 8
  store ptr %list_tags_alloc.i, ptr %list_tag_base_slot521.i, align 8
  %list_length_ptr_base522.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr523.i = getelementptr inbounds i32, ptr %list_length_ptr_base522.i, i64 %0
  %list_len524.i = load i32, ptr %list_length_ptr523.i, align 4
  %list_capacity_ptr_base525.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr526.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base525.i, i64 %0
  %list_capacity.i = load i32, ptr %list_capacity_ptr526.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len524.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %list_table_grow_after.i
  %list_capacity_doubled.i = shl i32 %list_capacity.i, 1
  %list_required_capacity.i = add i32 %list_len524.i, 1
  %list_new_capacity.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i, i32 %list_required_capacity.i)
  %list_value_bytes.i = shl i32 %list_new_capacity.i, 3
  %list_tag_bytes.i = shl i32 %list_new_capacity.i, 2
  %old_list_values.i = load ptr, ptr %list_value_base_slot519.i, align 8
  %new_list_values.i = tail call ptr @realloc(ptr %old_list_values.i, i32 %list_value_bytes.i)
  %new_list_tags.i = tail call ptr @realloc(ptr %list_tags_alloc.i, i32 %list_tag_bytes.i)
  store ptr %new_list_values.i, ptr %list_value_base_slot519.i, align 8
  store ptr %new_list_tags.i, ptr %list_tag_base_slot521.i, align 8
  store i32 %list_new_capacity.i, ptr %list_capacity_ptr526.i, align 4
  br label %list_grow_after.i

list_grow_after.i:                                ; preds = %list_grow.i, %list_table_grow_after.i
  %list_value_base_slot_base531.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot532.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base531.i, i64 %0
  %list_value_base533.i = load ptr, ptr %list_value_base_slot532.i, align 8
  %1 = sext i32 %list_len524.i to i64
  %list_value_ptr534.i = getelementptr inbounds double, ptr %list_value_base533.i, i64 %1
  %list_tag_base_slot_base535.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot536.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base535.i, i64 %0
  %list_tag_base537.i = load ptr, ptr %list_tag_base_slot536.i, align 8
  %list_tag_ptr538.i = getelementptr inbounds i32, ptr %list_tag_base537.i, i64 %1
  store double 4.000000e+00, ptr %list_value_ptr534.i, align 8
  store i32 0, ptr %list_tag_ptr538.i, align 4
  %list_len_inc.i = add i32 %list_len524.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr523.i, align 4
  %list_length_ptr_base540.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr541.i = getelementptr inbounds i32, ptr %list_length_ptr_base540.i, i64 %0
  %list_len542.i = load i32, ptr %list_length_ptr541.i, align 4
  %list_capacity_ptr_base544.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr545.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base544.i, i64 %0
  %list_capacity546.i = load i32, ptr %list_capacity_ptr545.i, align 4
  %list_needs_growth547.not.i = icmp ult i32 %list_len542.i, %list_capacity546.i
  br i1 %list_needs_growth547.not.i, label %list_grow_after549.i, label %list_grow548.i

list_grow548.i:                                   ; preds = %list_grow_after.i
  %list_capacity_doubled550.i = shl i32 %list_capacity546.i, 1
  %list_required_capacity551.i = add i32 %list_len542.i, 1
  %list_new_capacity553.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled550.i, i32 %list_required_capacity551.i)
  %list_value_bytes554.i = shl i32 %list_new_capacity553.i, 3
  %list_tag_bytes555.i = shl i32 %list_new_capacity553.i, 2
  %old_list_values560.i = load ptr, ptr %list_value_base_slot532.i, align 8
  %old_list_tags561.i = load ptr, ptr %list_tag_base_slot536.i, align 8
  %new_list_values562.i = tail call ptr @realloc(ptr %old_list_values560.i, i32 %list_value_bytes554.i)
  %new_list_tags563.i = tail call ptr @realloc(ptr %old_list_tags561.i, i32 %list_tag_bytes555.i)
  store ptr %new_list_values562.i, ptr %list_value_base_slot532.i, align 8
  store ptr %new_list_tags563.i, ptr %list_tag_base_slot536.i, align 8
  store i32 %list_new_capacity553.i, ptr %list_capacity_ptr545.i, align 4
  br label %list_grow_after549.i

list_grow_after549.i:                             ; preds = %list_grow548.i, %list_grow_after.i
  %list_value_base_slot_base565.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot566.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base565.i, i64 %0
  %list_value_base567.i = load ptr, ptr %list_value_base_slot566.i, align 8
  %2 = sext i32 %list_len542.i to i64
  %list_value_ptr568.i = getelementptr inbounds double, ptr %list_value_base567.i, i64 %2
  %list_tag_base_slot_base569.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot570.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base569.i, i64 %0
  %list_tag_base571.i = load ptr, ptr %list_tag_base_slot570.i, align 8
  %list_tag_ptr572.i = getelementptr inbounds i32, ptr %list_tag_base571.i, i64 %2
  store double 0.000000e+00, ptr %list_value_ptr568.i, align 8
  store i32 0, ptr %list_tag_ptr572.i, align 4
  %list_len_inc573.i = add i32 %list_len542.i, 1
  store i32 %list_len_inc573.i, ptr %list_length_ptr541.i, align 4
  %list_length_ptr_base575.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr576.i = getelementptr inbounds i32, ptr %list_length_ptr_base575.i, i64 %0
  %list_len577.i = load i32, ptr %list_length_ptr576.i, align 4
  %list_capacity_ptr_base579.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr580.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base579.i, i64 %0
  %list_capacity581.i = load i32, ptr %list_capacity_ptr580.i, align 4
  %list_needs_growth582.not.i = icmp ult i32 %list_len577.i, %list_capacity581.i
  br i1 %list_needs_growth582.not.i, label %list_grow_after584.i, label %list_grow583.i

list_grow583.i:                                   ; preds = %list_grow_after549.i
  %list_capacity_doubled585.i = shl i32 %list_capacity581.i, 1
  %list_required_capacity586.i = add i32 %list_len577.i, 1
  %list_new_capacity588.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled585.i, i32 %list_required_capacity586.i)
  %list_value_bytes589.i = shl i32 %list_new_capacity588.i, 3
  %list_tag_bytes590.i = shl i32 %list_new_capacity588.i, 2
  %old_list_values595.i = load ptr, ptr %list_value_base_slot566.i, align 8
  %old_list_tags596.i = load ptr, ptr %list_tag_base_slot570.i, align 8
  %new_list_values597.i = tail call ptr @realloc(ptr %old_list_values595.i, i32 %list_value_bytes589.i)
  %new_list_tags598.i = tail call ptr @realloc(ptr %old_list_tags596.i, i32 %list_tag_bytes590.i)
  store ptr %new_list_values597.i, ptr %list_value_base_slot566.i, align 8
  store ptr %new_list_tags598.i, ptr %list_tag_base_slot570.i, align 8
  store i32 %list_new_capacity588.i, ptr %list_capacity_ptr580.i, align 4
  br label %list_grow_after584.i

list_grow_after584.i:                             ; preds = %list_grow583.i, %list_grow_after549.i
  %list_value_base_slot_base600.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot601.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base600.i, i64 %0
  %list_value_base602.i = load ptr, ptr %list_value_base_slot601.i, align 8
  %3 = sext i32 %list_len577.i to i64
  %list_value_ptr603.i = getelementptr inbounds double, ptr %list_value_base602.i, i64 %3
  %list_tag_base_slot_base604.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot605.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base604.i, i64 %0
  %list_tag_base606.i = load ptr, ptr %list_tag_base_slot605.i, align 8
  %list_tag_ptr607.i = getelementptr inbounds i32, ptr %list_tag_base606.i, i64 %3
  store double 5.000000e+00, ptr %list_value_ptr603.i, align 8
  store i32 0, ptr %list_tag_ptr607.i, align 4
  %list_len_inc608.i = add i32 %list_len577.i, 1
  store i32 %list_len_inc608.i, ptr %list_length_ptr576.i, align 4
  %list_length_ptr_base620.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr621.i = getelementptr inbounds i32, ptr %list_length_ptr_base620.i, i64 %0
  %list_len622.i = load i32, ptr %list_length_ptr621.i, align 4
  %list_iter_len_f64.i = uitofp i32 %list_len622.i to double
  %iter_has_next_pos2870.not.i = icmp eq i32 %list_len622.i, 0
  br i1 %iter_has_next_pos2870.not.i, label %b224.i, label %for140_yield.i

for140_yield.i:                                   ; preds = %list_grow_after584.i, %b140.backedge.i
  %iter_next28692871.i = phi double [ %iter_next.i, %b140.backedge.i ], [ 0.000000e+00, %list_grow_after584.i ]
  %iter_next.i = fadd double %iter_next28692871.i, 1.000000e+00
  %container_iter_index.i = fptoui double %iter_next28692871.i to i32
  %list_value_base_slot_base638.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot639.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base638.i, i64 %0
  %list_value_base640.i = load ptr, ptr %list_value_base_slot639.i, align 8
  %4 = sext i32 %container_iter_index.i to i64
  %list_value_ptr641.i = getelementptr inbounds double, ptr %list_value_base640.i, i64 %4
  %list_value646.i = load double, ptr %list_value_ptr641.i, align 8
  %exc_before_div.i = load i32, ptr @pyib_exc_type, align 4
  %div_zero.i = fcmp oeq double %list_value646.i, 0.000000e+00
  %exc_after_div.i = select i1 %div_zero.i, i32 2, i32 %exc_before_div.i
  store i32 %exc_after_div.i, ptr @pyib_exc_type, align 4
  %exc_raised683.not.i = icmp eq i32 %exc_after_div.i, 0
  br i1 %exc_raised683.not.i, label %exc_cont684.i, label %exc_pad_180.i

exc_cont684.i:                                    ; preds = %for140_yield.i
  %floor_div.i = fdiv double 2.000000e+01, %list_value646.i
  %floor.i = tail call double @llvm.floor.f64(double %floor_div.i)
  %print_number_call842.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.206, double %floor.i)
  br label %b140.backedge.i

b140.backedge.i:                                  ; preds = %exc_cont684.i, %b188.i
  %iter_has_next_pos.i = fcmp olt double %iter_next.i, %list_iter_len_f64.i
  br i1 %iter_has_next_pos.i, label %for140_yield.i, label %b224.i

list_table_grow1730.i:                            ; preds = %b224.i
  %list_table_is_empty1732.i = icmp eq i32 %list_table_capacity1728.i, 0
  %list_table_doubled1733.i = shl i32 %list_table_capacity1728.i, 1
  %list_table_new_capacity1734.i = select i1 %list_table_is_empty1732.i, i32 256, i32 %list_table_doubled1733.i
  %list_table_ptr_bytes1735.i = shl i32 %list_table_new_capacity1734.i, 3
  %list_table_i32_bytes1736.i = shl i32 %list_table_new_capacity1734.i, 2
  %list_table_old1737.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new1738.i = tail call ptr @realloc(ptr %list_table_old1737.i, i32 %list_table_ptr_bytes1735.i)
  store ptr %list_table_new1738.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old1739.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new1740.i = tail call ptr @realloc(ptr %list_table_old1739.i, i32 %list_table_ptr_bytes1735.i)
  store ptr %list_table_new1740.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old1741.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new1742.i = tail call ptr @realloc(ptr %list_table_old1741.i, i32 %list_table_i32_bytes1736.i)
  store ptr %list_table_new1742.i, ptr @pyib_list_lengths, align 8
  %list_table_old1743.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new1744.i = tail call ptr @realloc(ptr %list_table_old1743.i, i32 %list_table_i32_bytes1736.i)
  store ptr %list_table_new1744.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity1734.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after1731.i

list_table_grow_after1731.i:                      ; preds = %list_table_grow1730.i, %b224.i
  %list_length_ptr_base1745.i = load ptr, ptr @pyib_list_lengths, align 8
  %5 = sext i32 %list_id1726.i to i64
  %list_length_ptr1746.i = getelementptr inbounds i32, ptr %list_length_ptr_base1745.i, i64 %5
  store i32 0, ptr %list_length_ptr1746.i, align 4
  %list_capacity_ptr_base1747.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1748.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1747.i, i64 %5
  store i32 8, ptr %list_capacity_ptr1748.i, align 4
  %list_values_alloc1749.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc1750.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base1751.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1752.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1751.i, i64 %5
  %list_tag_base_slot_base1753.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1754.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1753.i, i64 %5
  store ptr %list_values_alloc1749.i, ptr %list_value_base_slot1752.i, align 8
  store ptr %list_tags_alloc1750.i, ptr %list_tag_base_slot1754.i, align 8
  %list_length_ptr_base1757.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1758.i = getelementptr inbounds i32, ptr %list_length_ptr_base1757.i, i64 %5
  %list_len1759.i = load i32, ptr %list_length_ptr1758.i, align 4
  %list_capacity_ptr_base1761.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1762.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1761.i, i64 %5
  %list_capacity1763.i = load i32, ptr %list_capacity_ptr1762.i, align 4
  %list_needs_growth1764.not.i = icmp ult i32 %list_len1759.i, %list_capacity1763.i
  br i1 %list_needs_growth1764.not.i, label %list_grow_after1766.i, label %list_grow1765.i

list_grow1765.i:                                  ; preds = %list_table_grow_after1731.i
  %list_capacity_doubled1767.i = shl i32 %list_capacity1763.i, 1
  %list_required_capacity1768.i = add i32 %list_len1759.i, 1
  %list_new_capacity1770.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1767.i, i32 %list_required_capacity1768.i)
  %list_value_bytes1771.i = shl i32 %list_new_capacity1770.i, 3
  %list_tag_bytes1772.i = shl i32 %list_new_capacity1770.i, 2
  %old_list_values1777.i = load ptr, ptr %list_value_base_slot1752.i, align 8
  %new_list_values1779.i = tail call ptr @realloc(ptr %old_list_values1777.i, i32 %list_value_bytes1771.i)
  %new_list_tags1780.i = tail call ptr @realloc(ptr %list_tags_alloc1750.i, i32 %list_tag_bytes1772.i)
  store ptr %new_list_values1779.i, ptr %list_value_base_slot1752.i, align 8
  store ptr %new_list_tags1780.i, ptr %list_tag_base_slot1754.i, align 8
  store i32 %list_new_capacity1770.i, ptr %list_capacity_ptr1762.i, align 4
  br label %list_grow_after1766.i

list_grow_after1766.i:                            ; preds = %list_grow1765.i, %list_table_grow_after1731.i
  %list_value_base_slot_base1782.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1783.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1782.i, i64 %5
  %list_value_base1784.i = load ptr, ptr %list_value_base_slot1783.i, align 8
  %6 = sext i32 %list_len1759.i to i64
  %list_value_ptr1785.i = getelementptr inbounds double, ptr %list_value_base1784.i, i64 %6
  %list_tag_base_slot_base1786.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1787.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1786.i, i64 %5
  %list_tag_base1788.i = load ptr, ptr %list_tag_base_slot1787.i, align 8
  %list_tag_ptr1789.i = getelementptr inbounds i32, ptr %list_tag_base1788.i, i64 %6
  store double 5.000000e+00, ptr %list_value_ptr1785.i, align 8
  store i32 0, ptr %list_tag_ptr1789.i, align 4
  %list_len_inc1790.i = add i32 %list_len1759.i, 1
  store i32 %list_len_inc1790.i, ptr %list_length_ptr1758.i, align 4
  %list_length_ptr_base1792.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1793.i = getelementptr inbounds i32, ptr %list_length_ptr_base1792.i, i64 %5
  %list_len1794.i = load i32, ptr %list_length_ptr1793.i, align 4
  %list_capacity_ptr_base1796.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1797.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1796.i, i64 %5
  %list_capacity1798.i = load i32, ptr %list_capacity_ptr1797.i, align 4
  %list_needs_growth1799.not.i = icmp ult i32 %list_len1794.i, %list_capacity1798.i
  br i1 %list_needs_growth1799.not.i, label %list_grow_after1801.i, label %list_grow1800.i

list_grow1800.i:                                  ; preds = %list_grow_after1766.i
  %list_capacity_doubled1802.i = shl i32 %list_capacity1798.i, 1
  %list_required_capacity1803.i = add i32 %list_len1794.i, 1
  %list_new_capacity1805.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1802.i, i32 %list_required_capacity1803.i)
  %list_value_bytes1806.i = shl i32 %list_new_capacity1805.i, 3
  %list_tag_bytes1807.i = shl i32 %list_new_capacity1805.i, 2
  %old_list_values1812.i = load ptr, ptr %list_value_base_slot1783.i, align 8
  %old_list_tags1813.i = load ptr, ptr %list_tag_base_slot1787.i, align 8
  %new_list_values1814.i = tail call ptr @realloc(ptr %old_list_values1812.i, i32 %list_value_bytes1806.i)
  %new_list_tags1815.i = tail call ptr @realloc(ptr %old_list_tags1813.i, i32 %list_tag_bytes1807.i)
  store ptr %new_list_values1814.i, ptr %list_value_base_slot1783.i, align 8
  store ptr %new_list_tags1815.i, ptr %list_tag_base_slot1787.i, align 8
  store i32 %list_new_capacity1805.i, ptr %list_capacity_ptr1797.i, align 4
  br label %list_grow_after1801.i

list_grow_after1801.i:                            ; preds = %list_grow1800.i, %list_grow_after1766.i
  %list_value_base_slot_base1817.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1818.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1817.i, i64 %5
  %list_value_base1819.i = load ptr, ptr %list_value_base_slot1818.i, align 8
  %7 = sext i32 %list_len1794.i to i64
  %list_value_ptr1820.i = getelementptr inbounds double, ptr %list_value_base1819.i, i64 %7
  %list_tag_base_slot_base1821.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1822.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1821.i, i64 %5
  %list_tag_base1823.i = load ptr, ptr %list_tag_base_slot1822.i, align 8
  %list_tag_ptr1824.i = getelementptr inbounds i32, ptr %list_tag_base1823.i, i64 %7
  store double 2.000000e+00, ptr %list_value_ptr1820.i, align 8
  store i32 0, ptr %list_tag_ptr1824.i, align 4
  %list_len_inc1825.i = add i32 %list_len1794.i, 1
  store i32 %list_len_inc1825.i, ptr %list_length_ptr1793.i, align 4
  %list_length_ptr_base1827.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1828.i = getelementptr inbounds i32, ptr %list_length_ptr_base1827.i, i64 %5
  %list_len1829.i = load i32, ptr %list_length_ptr1828.i, align 4
  %list_capacity_ptr_base1831.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1832.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1831.i, i64 %5
  %list_capacity1833.i = load i32, ptr %list_capacity_ptr1832.i, align 4
  %list_needs_growth1834.not.i = icmp ult i32 %list_len1829.i, %list_capacity1833.i
  br i1 %list_needs_growth1834.not.i, label %list_grow_after1836.i, label %list_grow1835.i

list_grow1835.i:                                  ; preds = %list_grow_after1801.i
  %list_capacity_doubled1837.i = shl i32 %list_capacity1833.i, 1
  %list_required_capacity1838.i = add i32 %list_len1829.i, 1
  %list_new_capacity1840.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1837.i, i32 %list_required_capacity1838.i)
  %list_value_bytes1841.i = shl i32 %list_new_capacity1840.i, 3
  %list_tag_bytes1842.i = shl i32 %list_new_capacity1840.i, 2
  %old_list_values1847.i = load ptr, ptr %list_value_base_slot1818.i, align 8
  %old_list_tags1848.i = load ptr, ptr %list_tag_base_slot1822.i, align 8
  %new_list_values1849.i = tail call ptr @realloc(ptr %old_list_values1847.i, i32 %list_value_bytes1841.i)
  %new_list_tags1850.i = tail call ptr @realloc(ptr %old_list_tags1848.i, i32 %list_tag_bytes1842.i)
  store ptr %new_list_values1849.i, ptr %list_value_base_slot1818.i, align 8
  store ptr %new_list_tags1850.i, ptr %list_tag_base_slot1822.i, align 8
  store i32 %list_new_capacity1840.i, ptr %list_capacity_ptr1832.i, align 4
  br label %list_grow_after1836.i

list_grow_after1836.i:                            ; preds = %list_grow1835.i, %list_grow_after1801.i
  %list_value_base_slot_base1852.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1853.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1852.i, i64 %5
  %list_value_base1854.i = load ptr, ptr %list_value_base_slot1853.i, align 8
  %8 = sext i32 %list_len1829.i to i64
  %list_value_ptr1855.i = getelementptr inbounds double, ptr %list_value_base1854.i, i64 %8
  %list_tag_base_slot_base1856.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1857.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1856.i, i64 %5
  %list_tag_base1858.i = load ptr, ptr %list_tag_base_slot1857.i, align 8
  %list_tag_ptr1859.i = getelementptr inbounds i32, ptr %list_tag_base1858.i, i64 %8
  store double 0.000000e+00, ptr %list_value_ptr1855.i, align 8
  store i32 0, ptr %list_tag_ptr1859.i, align 4
  %list_len_inc1860.i = add i32 %list_len1829.i, 1
  store i32 %list_len_inc1860.i, ptr %list_length_ptr1828.i, align 4
  %list_length_ptr_base1862.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1863.i = getelementptr inbounds i32, ptr %list_length_ptr_base1862.i, i64 %5
  %list_len1864.i = load i32, ptr %list_length_ptr1863.i, align 4
  %list_capacity_ptr_base1866.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1867.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1866.i, i64 %5
  %list_capacity1868.i = load i32, ptr %list_capacity_ptr1867.i, align 4
  %list_needs_growth1869.not.i = icmp ult i32 %list_len1864.i, %list_capacity1868.i
  br i1 %list_needs_growth1869.not.i, label %list_grow_after1871.i, label %list_grow1870.i

list_grow1870.i:                                  ; preds = %list_grow_after1836.i
  %list_capacity_doubled1872.i = shl i32 %list_capacity1868.i, 1
  %list_required_capacity1873.i = add i32 %list_len1864.i, 1
  %list_new_capacity1875.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1872.i, i32 %list_required_capacity1873.i)
  %list_value_bytes1876.i = shl i32 %list_new_capacity1875.i, 3
  %list_tag_bytes1877.i = shl i32 %list_new_capacity1875.i, 2
  %old_list_values1882.i = load ptr, ptr %list_value_base_slot1853.i, align 8
  %old_list_tags1883.i = load ptr, ptr %list_tag_base_slot1857.i, align 8
  %new_list_values1884.i = tail call ptr @realloc(ptr %old_list_values1882.i, i32 %list_value_bytes1876.i)
  %new_list_tags1885.i = tail call ptr @realloc(ptr %old_list_tags1883.i, i32 %list_tag_bytes1877.i)
  store ptr %new_list_values1884.i, ptr %list_value_base_slot1853.i, align 8
  store ptr %new_list_tags1885.i, ptr %list_tag_base_slot1857.i, align 8
  store i32 %list_new_capacity1875.i, ptr %list_capacity_ptr1867.i, align 4
  br label %list_grow_after1871.i

list_grow_after1871.i:                            ; preds = %list_grow1870.i, %list_grow_after1836.i
  %list_value_base_slot_base1887.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1888.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1887.i, i64 %5
  %list_value_base1889.i = load ptr, ptr %list_value_base_slot1888.i, align 8
  %9 = sext i32 %list_len1864.i to i64
  %list_value_ptr1890.i = getelementptr inbounds double, ptr %list_value_base1889.i, i64 %9
  %list_tag_base_slot_base1891.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1892.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1891.i, i64 %5
  %list_tag_base1893.i = load ptr, ptr %list_tag_base_slot1892.i, align 8
  %list_tag_ptr1894.i = getelementptr inbounds i32, ptr %list_tag_base1893.i, i64 %9
  store double 4.000000e+00, ptr %list_value_ptr1890.i, align 8
  store i32 0, ptr %list_tag_ptr1894.i, align 4
  %list_len_inc1895.i = add i32 %list_len1864.i, 1
  store i32 %list_len_inc1895.i, ptr %list_length_ptr1863.i, align 4
  %list_length_ptr_base1897.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1898.i = getelementptr inbounds i32, ptr %list_length_ptr_base1897.i, i64 %5
  %list_len1899.i = load i32, ptr %list_length_ptr1898.i, align 4
  %list_capacity_ptr_base1901.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1902.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1901.i, i64 %5
  %list_capacity1903.i = load i32, ptr %list_capacity_ptr1902.i, align 4
  %list_needs_growth1904.not.i = icmp ult i32 %list_len1899.i, %list_capacity1903.i
  br i1 %list_needs_growth1904.not.i, label %list_grow_after1906.i, label %list_grow1905.i

list_grow1905.i:                                  ; preds = %list_grow_after1871.i
  %list_capacity_doubled1907.i = shl i32 %list_capacity1903.i, 1
  %list_required_capacity1908.i = add i32 %list_len1899.i, 1
  %list_new_capacity1910.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1907.i, i32 %list_required_capacity1908.i)
  %list_value_bytes1911.i = shl i32 %list_new_capacity1910.i, 3
  %list_tag_bytes1912.i = shl i32 %list_new_capacity1910.i, 2
  %old_list_values1917.i = load ptr, ptr %list_value_base_slot1888.i, align 8
  %old_list_tags1918.i = load ptr, ptr %list_tag_base_slot1892.i, align 8
  %new_list_values1919.i = tail call ptr @realloc(ptr %old_list_values1917.i, i32 %list_value_bytes1911.i)
  %new_list_tags1920.i = tail call ptr @realloc(ptr %old_list_tags1918.i, i32 %list_tag_bytes1912.i)
  store ptr %new_list_values1919.i, ptr %list_value_base_slot1888.i, align 8
  store ptr %new_list_tags1920.i, ptr %list_tag_base_slot1892.i, align 8
  store i32 %list_new_capacity1910.i, ptr %list_capacity_ptr1902.i, align 4
  br label %list_grow_after1906.i

list_grow_after1906.i:                            ; preds = %list_grow1905.i, %list_grow_after1871.i
  %list_value_base_slot_base1922.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1923.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1922.i, i64 %5
  %list_value_base1924.i = load ptr, ptr %list_value_base_slot1923.i, align 8
  %10 = sext i32 %list_len1899.i to i64
  %list_value_ptr1925.i = getelementptr inbounds double, ptr %list_value_base1924.i, i64 %10
  %list_tag_base_slot_base1926.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1927.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1926.i, i64 %5
  %list_tag_base1928.i = load ptr, ptr %list_tag_base_slot1927.i, align 8
  %list_tag_ptr1929.i = getelementptr inbounds i32, ptr %list_tag_base1928.i, i64 %10
  store double 0.000000e+00, ptr %list_value_ptr1925.i, align 8
  store i32 0, ptr %list_tag_ptr1929.i, align 4
  %list_len_inc1930.i = add i32 %list_len1899.i, 1
  store i32 %list_len_inc1930.i, ptr %list_length_ptr1898.i, align 4
  %list_length_ptr_base1932.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1933.i = getelementptr inbounds i32, ptr %list_length_ptr_base1932.i, i64 %5
  %list_len1934.i = load i32, ptr %list_length_ptr1933.i, align 4
  %list_capacity_ptr_base1936.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1937.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1936.i, i64 %5
  %list_capacity1938.i = load i32, ptr %list_capacity_ptr1937.i, align 4
  %list_needs_growth1939.not.i = icmp ult i32 %list_len1934.i, %list_capacity1938.i
  br i1 %list_needs_growth1939.not.i, label %list_grow_after1941.i, label %list_grow1940.i

list_grow1940.i:                                  ; preds = %list_grow_after1906.i
  %list_capacity_doubled1942.i = shl i32 %list_capacity1938.i, 1
  %list_required_capacity1943.i = add i32 %list_len1934.i, 1
  %list_new_capacity1945.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1942.i, i32 %list_required_capacity1943.i)
  %list_value_bytes1946.i = shl i32 %list_new_capacity1945.i, 3
  %list_tag_bytes1947.i = shl i32 %list_new_capacity1945.i, 2
  %old_list_values1952.i = load ptr, ptr %list_value_base_slot1923.i, align 8
  %old_list_tags1953.i = load ptr, ptr %list_tag_base_slot1927.i, align 8
  %new_list_values1954.i = tail call ptr @realloc(ptr %old_list_values1952.i, i32 %list_value_bytes1946.i)
  %new_list_tags1955.i = tail call ptr @realloc(ptr %old_list_tags1953.i, i32 %list_tag_bytes1947.i)
  store ptr %new_list_values1954.i, ptr %list_value_base_slot1923.i, align 8
  store ptr %new_list_tags1955.i, ptr %list_tag_base_slot1927.i, align 8
  store i32 %list_new_capacity1945.i, ptr %list_capacity_ptr1937.i, align 4
  br label %list_grow_after1941.i

list_grow_after1941.i:                            ; preds = %list_grow1940.i, %list_grow_after1906.i
  %list_value_base_slot_base1957.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1958.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1957.i, i64 %5
  %list_value_base1959.i = load ptr, ptr %list_value_base_slot1958.i, align 8
  %11 = sext i32 %list_len1934.i to i64
  %list_value_ptr1960.i = getelementptr inbounds double, ptr %list_value_base1959.i, i64 %11
  %list_tag_base_slot_base1961.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1962.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1961.i, i64 %5
  %list_tag_base1963.i = load ptr, ptr %list_tag_base_slot1962.i, align 8
  %list_tag_ptr1964.i = getelementptr inbounds i32, ptr %list_tag_base1963.i, i64 %11
  store double 1.000000e+01, ptr %list_value_ptr1960.i, align 8
  store i32 0, ptr %list_tag_ptr1964.i, align 4
  %list_len_inc1965.i = add i32 %list_len1934.i, 1
  store i32 %list_len_inc1965.i, ptr %list_length_ptr1933.i, align 4
  %list_length_ptr_base1977.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1978.i = getelementptr inbounds i32, ptr %list_length_ptr_base1977.i, i64 %5
  %list_len1979.i = load i32, ptr %list_length_ptr1978.i, align 4
  %list_iter_len_f641980.i = uitofp i32 %list_len1979.i to double
  %iter_has_next_pos19992873.not.i = icmp eq i32 %list_len1979.i, 0
  br i1 %iter_has_next_pos19992873.not.i, label %b394.i, label %for338_yield.lr.ph.i

for338_yield.lr.ph.i:                             ; preds = %list_grow_after1941.i
  %pyib_exc_type.promoted.i = load i32, ptr @pyib_exc_type, align 4
  %list_value_base2017.i = load ptr, ptr %list_value_base_slot1958.i, align 8
  br label %for338_yield.i

for338_yield.i:                                   ; preds = %b338.backedge.i, %for338_yield.lr.ph.i
  %total_ptr.02875.i = phi double [ 0.000000e+00, %for338_yield.lr.ph.i ], [ %fadd.i, %b338.backedge.i ]
  %iter_next200228722874.i = phi double [ 0.000000e+00, %for338_yield.lr.ph.i ], [ %iter_next2002.i, %b338.backedge.i ]
  %12 = phi i32 [ %pyib_exc_type.promoted.i, %for338_yield.lr.ph.i ], [ %14, %b338.backedge.i ]
  %iter_next2002.i = fadd double %iter_next200228722874.i, 1.000000e+00
  %container_iter_index2013.i = fptoui double %iter_next200228722874.i to i32
  %13 = sext i32 %container_iter_index2013.i to i64
  %list_value_ptr2018.i = getelementptr inbounds double, ptr %list_value_base2017.i, i64 %13
  %list_value2023.i = load double, ptr %list_value_ptr2018.i, align 8
  %div_zero2066.i = fcmp oeq double %list_value2023.i, 0.000000e+00
  %exc_after_div2067.i = select i1 %div_zero2066.i, i32 2, i32 %12
  %exc_raised2075.not.i = icmp eq i32 %exc_after_div2067.i, 0
  br i1 %exc_raised2075.not.i, label %exc_cont2076.i, label %exc_pad_362.i

exc_cont2076.i:                                   ; preds = %for338_yield.i
  %floor_div2068.i = fdiv double 1.000000e+02, %list_value2023.i
  %floor2069.i = tail call double @llvm.floor.f64(double %floor_div2068.i)
  br label %b338.backedge.i

b338.backedge.i:                                  ; preds = %exc_pad_362.i, %exc_cont2076.i
  %floor2069.i.sink = phi double [ %floor2069.i, %exc_cont2076.i ], [ 1.000000e+00, %exc_pad_362.i ]
  %14 = phi i32 [ %exc_after_div2067.i, %exc_cont2076.i ], [ 0, %exc_pad_362.i ]
  %fadd.i = fadd double %total_ptr.02875.i, %floor2069.i.sink
  %iter_has_next_pos1999.i = fcmp olt double %iter_next2002.i, %list_iter_len_f641980.i
  br i1 %iter_has_next_pos1999.i, label %for338_yield.i, label %b338.b394_crit_edge.i

py_main.exit:                                     ; preds = %b128.i, %b216.i, %b386.i, %b394.i
  %main_exc = load i32, ptr @pyib_exc_type, align 4
  switch i32 %main_exc, label %default.unreachable [
    i32 0, label %main_done
    i32 1, label %uncaught_case
    i32 2, label %uncaught_case5
  ]

main_done:                                        ; preds = %py_main.exit
  ret i32 0

uncaught_case:                                    ; preds = %py_main.exit
  %write_stderr = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_Exception_, i32 10)
  tail call void @exit(i32 1)
  unreachable

uncaught_case5:                                   ; preds = %py_main.exit
  %write_stderr17 = tail call i32 @write(i32 2, ptr nonnull @pyib_msg_ZeroDivisionError_, i32 18)
  tail call void @exit(i32 1)
  unreachable

default.unreachable:                              ; preds = %py_main.exit
  unreachable
}

declare i32 @write(i32, ptr, i32) local_unnamed_addr

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #2

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #1

attributes #0 = { mustprogress nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #1 = { nofree nounwind }
attributes #2 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
