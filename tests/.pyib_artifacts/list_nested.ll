; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global ptr null
@pyib_list_tag_ptrs = internal unnamed_addr global ptr null
@pyib_list_lengths = internal unnamed_addr global ptr null
@pyib_list_capacities = internal unnamed_addr global ptr null
@pyib_next_list_id = internal unnamed_addr global i32 0
@pyib_list_table_capacity = internal unnamed_addr global i32 0
@list_comma.32 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.33 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.42 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.50 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.51 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.52 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.53 = private unnamed_addr constant [5 x i8] c"True\00", align 1

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr nocapture noundef readonly, ...) local_unnamed_addr #0

declare ptr @malloc(i32) local_unnamed_addr

declare ptr @realloc(ptr, i32) local_unnamed_addr

define noundef i32 @main() local_unnamed_addr {
entry:
  %list_id.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i = add i32 %list_id.i, 1
  store i32 %next_list_id.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not.i = icmp ult i32 %list_id.i, %list_table_capacity.i
  br i1 %list_table_needs_growth.not.i, label %list_table_grow_after.i, label %list_table_grow.i

b90.i:                                            ; preds = %list_grow_after1076.i, %list_table_grow_after844.i
  %list_length_ptr_base1124.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1125.i = getelementptr inbounds i32, ptr %list_length_ptr_base1124.i, i64 %23
  %list_len1126.i = load i32, ptr %list_length_ptr1125.i, align 4
  %list_iter_len_f641127.i = uitofp i32 %list_len1126.i to double
  %iter_has_next_pos11461487.not.i = icmp eq i32 %list_len1126.i, 0
  br i1 %iter_has_next_pos11461487.not.i, label %py_main.exit, label %for94_yield.i

list_table_grow.i:                                ; preds = %entry
  %list_table_is_empty.i = icmp eq i32 %list_table_capacity.i, 0
  %list_table_doubled.i = shl i32 %list_table_capacity.i, 1
  %list_table_new_capacity.i = select i1 %list_table_is_empty.i, i32 256, i32 %list_table_doubled.i
  %list_table_ptr_bytes.i = shl i32 %list_table_new_capacity.i, 3
  %list_table_i32_bytes.i = shl i32 %list_table_new_capacity.i, 2
  %list_table_old.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new.i = tail call ptr @realloc(ptr %list_table_old.i, i32 %list_table_ptr_bytes.i)
  store ptr %list_table_new.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old13.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new14.i = tail call ptr @realloc(ptr %list_table_old13.i, i32 %list_table_ptr_bytes.i)
  store ptr %list_table_new14.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old15.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new16.i = tail call ptr @realloc(ptr %list_table_old15.i, i32 %list_table_i32_bytes.i)
  store ptr %list_table_new16.i, ptr @pyib_list_lengths, align 8
  %list_table_old17.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new18.i = tail call ptr @realloc(ptr %list_table_old17.i, i32 %list_table_i32_bytes.i)
  store ptr %list_table_new18.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after.i

list_table_grow_after.i:                          ; preds = %list_table_grow.i, %entry
  %list_length_ptr_base.i = load ptr, ptr @pyib_list_lengths, align 8
  %0 = sext i32 %list_id.i to i64
  %list_length_ptr.i = getelementptr inbounds i32, ptr %list_length_ptr_base.i, i64 %0
  store i32 0, ptr %list_length_ptr.i, align 4
  %list_capacity_ptr_base.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base.i, i64 %0
  store i32 8, ptr %list_capacity_ptr.i, align 4
  %list_values_alloc.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base.i, i64 %0
  %list_tag_base_slot_base.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base.i, i64 %0
  store ptr %list_values_alloc.i, ptr %list_value_base_slot.i, align 8
  store ptr %list_tags_alloc.i, ptr %list_tag_base_slot.i, align 8
  %seq_id_f64.i = uitofp i32 %list_id.i to double
  %list_length_ptr_base19.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr20.i = getelementptr inbounds i32, ptr %list_length_ptr_base19.i, i64 %0
  %list_len.i = load i32, ptr %list_length_ptr20.i, align 4
  %list_capacity_ptr_base21.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr22.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base21.i, i64 %0
  %list_capacity.i = load i32, ptr %list_capacity_ptr22.i, align 4
  %list_needs_growth.not.i = icmp ult i32 %list_len.i, %list_capacity.i
  br i1 %list_needs_growth.not.i, label %list_grow_after.i, label %list_grow.i

list_grow.i:                                      ; preds = %list_table_grow_after.i
  %list_capacity_doubled.i = shl i32 %list_capacity.i, 1
  %list_required_capacity.i = add i32 %list_len.i, 1
  %list_new_capacity.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled.i, i32 %list_required_capacity.i)
  %list_value_bytes.i = shl i32 %list_new_capacity.i, 3
  %list_tag_bytes.i = shl i32 %list_new_capacity.i, 2
  %old_list_values.i = load ptr, ptr %list_value_base_slot.i, align 8
  %new_list_values.i = tail call ptr @realloc(ptr %old_list_values.i, i32 %list_value_bytes.i)
  %new_list_tags.i = tail call ptr @realloc(ptr %list_tags_alloc.i, i32 %list_tag_bytes.i)
  store ptr %new_list_values.i, ptr %list_value_base_slot.i, align 8
  store ptr %new_list_tags.i, ptr %list_tag_base_slot.i, align 8
  store i32 %list_new_capacity.i, ptr %list_capacity_ptr22.i, align 4
  br label %list_grow_after.i

list_grow_after.i:                                ; preds = %list_grow.i, %list_table_grow_after.i
  %list_value_base_slot_base27.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot28.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base27.i, i64 %0
  %list_value_base.i = load ptr, ptr %list_value_base_slot28.i, align 8
  %1 = sext i32 %list_len.i to i64
  %list_value_ptr.i = getelementptr inbounds double, ptr %list_value_base.i, i64 %1
  %list_tag_base_slot_base29.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot30.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base29.i, i64 %0
  %list_tag_base.i = load ptr, ptr %list_tag_base_slot30.i, align 8
  %list_tag_ptr.i = getelementptr inbounds i32, ptr %list_tag_base.i, i64 %1
  store double 1.000000e+00, ptr %list_value_ptr.i, align 8
  store i32 0, ptr %list_tag_ptr.i, align 4
  %list_len_inc.i = add i32 %list_len.i, 1
  store i32 %list_len_inc.i, ptr %list_length_ptr20.i, align 4
  %list_length_ptr_base32.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr33.i = getelementptr inbounds i32, ptr %list_length_ptr_base32.i, i64 %0
  %list_len34.i = load i32, ptr %list_length_ptr33.i, align 4
  %list_capacity_ptr_base36.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr37.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base36.i, i64 %0
  %list_capacity38.i = load i32, ptr %list_capacity_ptr37.i, align 4
  %list_needs_growth39.not.i = icmp ult i32 %list_len34.i, %list_capacity38.i
  br i1 %list_needs_growth39.not.i, label %list_grow_after41.i, label %list_grow40.i

list_grow40.i:                                    ; preds = %list_grow_after.i
  %list_capacity_doubled42.i = shl i32 %list_capacity38.i, 1
  %list_required_capacity43.i = add i32 %list_len34.i, 1
  %list_new_capacity45.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled42.i, i32 %list_required_capacity43.i)
  %list_value_bytes46.i = shl i32 %list_new_capacity45.i, 3
  %list_tag_bytes47.i = shl i32 %list_new_capacity45.i, 2
  %old_list_values52.i = load ptr, ptr %list_value_base_slot28.i, align 8
  %old_list_tags53.i = load ptr, ptr %list_tag_base_slot30.i, align 8
  %new_list_values54.i = tail call ptr @realloc(ptr %old_list_values52.i, i32 %list_value_bytes46.i)
  %new_list_tags55.i = tail call ptr @realloc(ptr %old_list_tags53.i, i32 %list_tag_bytes47.i)
  store ptr %new_list_values54.i, ptr %list_value_base_slot28.i, align 8
  store ptr %new_list_tags55.i, ptr %list_tag_base_slot30.i, align 8
  store i32 %list_new_capacity45.i, ptr %list_capacity_ptr37.i, align 4
  br label %list_grow_after41.i

list_grow_after41.i:                              ; preds = %list_grow40.i, %list_grow_after.i
  %list_value_base_slot_base57.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot58.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base57.i, i64 %0
  %list_value_base59.i = load ptr, ptr %list_value_base_slot58.i, align 8
  %2 = sext i32 %list_len34.i to i64
  %list_value_ptr60.i = getelementptr inbounds double, ptr %list_value_base59.i, i64 %2
  %list_tag_base_slot_base61.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot62.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base61.i, i64 %0
  %list_tag_base63.i = load ptr, ptr %list_tag_base_slot62.i, align 8
  %list_tag_ptr64.i = getelementptr inbounds i32, ptr %list_tag_base63.i, i64 %2
  store double 2.000000e+00, ptr %list_value_ptr60.i, align 8
  store i32 0, ptr %list_tag_ptr64.i, align 4
  %list_len_inc65.i = add i32 %list_len34.i, 1
  store i32 %list_len_inc65.i, ptr %list_length_ptr33.i, align 4
  %list_id90.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id91.i = add i32 %list_id90.i, 1
  store i32 %next_list_id91.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity92.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth93.not.i = icmp ult i32 %list_id90.i, %list_table_capacity92.i
  br i1 %list_table_needs_growth93.not.i, label %list_table_grow_after95.i, label %list_table_grow94.i

list_table_grow94.i:                              ; preds = %list_grow_after41.i
  %list_table_is_empty96.i = icmp eq i32 %list_table_capacity92.i, 0
  %list_table_doubled97.i = shl i32 %list_table_capacity92.i, 1
  %list_table_new_capacity98.i = select i1 %list_table_is_empty96.i, i32 256, i32 %list_table_doubled97.i
  %list_table_ptr_bytes99.i = shl i32 %list_table_new_capacity98.i, 3
  %list_table_i32_bytes100.i = shl i32 %list_table_new_capacity98.i, 2
  %list_table_new102.i = tail call ptr @realloc(ptr %list_value_base_slot_base57.i, i32 %list_table_ptr_bytes99.i)
  store ptr %list_table_new102.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old103.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new104.i = tail call ptr @realloc(ptr %list_table_old103.i, i32 %list_table_ptr_bytes99.i)
  store ptr %list_table_new104.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old105.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new106.i = tail call ptr @realloc(ptr %list_table_old105.i, i32 %list_table_i32_bytes100.i)
  store ptr %list_table_new106.i, ptr @pyib_list_lengths, align 8
  %list_table_old107.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new108.i = tail call ptr @realloc(ptr %list_table_old107.i, i32 %list_table_i32_bytes100.i)
  store ptr %list_table_new108.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity98.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after95.i

list_table_grow_after95.i:                        ; preds = %list_table_grow94.i, %list_grow_after41.i
  %list_length_ptr_base109.i = load ptr, ptr @pyib_list_lengths, align 8
  %3 = sext i32 %list_id90.i to i64
  %list_length_ptr110.i = getelementptr inbounds i32, ptr %list_length_ptr_base109.i, i64 %3
  store i32 0, ptr %list_length_ptr110.i, align 4
  %list_capacity_ptr_base111.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr112.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base111.i, i64 %3
  store i32 8, ptr %list_capacity_ptr112.i, align 4
  %list_values_alloc113.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc114.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base115.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot116.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base115.i, i64 %3
  %list_tag_base_slot_base117.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot118.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base117.i, i64 %3
  store ptr %list_values_alloc113.i, ptr %list_value_base_slot116.i, align 8
  store ptr %list_tags_alloc114.i, ptr %list_tag_base_slot118.i, align 8
  %seq_id_f64119.i = uitofp i32 %list_id90.i to double
  %list_length_ptr_base121.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr122.i = getelementptr inbounds i32, ptr %list_length_ptr_base121.i, i64 %3
  %list_len123.i = load i32, ptr %list_length_ptr122.i, align 4
  %list_capacity_ptr_base125.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr126.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base125.i, i64 %3
  %list_capacity127.i = load i32, ptr %list_capacity_ptr126.i, align 4
  %list_needs_growth128.not.i = icmp ult i32 %list_len123.i, %list_capacity127.i
  br i1 %list_needs_growth128.not.i, label %list_grow_after130.i, label %list_grow129.i

list_grow129.i:                                   ; preds = %list_table_grow_after95.i
  %list_capacity_doubled131.i = shl i32 %list_capacity127.i, 1
  %list_required_capacity132.i = add i32 %list_len123.i, 1
  %list_new_capacity134.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled131.i, i32 %list_required_capacity132.i)
  %list_value_bytes135.i = shl i32 %list_new_capacity134.i, 3
  %list_tag_bytes136.i = shl i32 %list_new_capacity134.i, 2
  %old_list_values141.i = load ptr, ptr %list_value_base_slot116.i, align 8
  %new_list_values143.i = tail call ptr @realloc(ptr %old_list_values141.i, i32 %list_value_bytes135.i)
  %new_list_tags144.i = tail call ptr @realloc(ptr %list_tags_alloc114.i, i32 %list_tag_bytes136.i)
  store ptr %new_list_values143.i, ptr %list_value_base_slot116.i, align 8
  store ptr %new_list_tags144.i, ptr %list_tag_base_slot118.i, align 8
  store i32 %list_new_capacity134.i, ptr %list_capacity_ptr126.i, align 4
  br label %list_grow_after130.i

list_grow_after130.i:                             ; preds = %list_grow129.i, %list_table_grow_after95.i
  %list_value_base_slot_base146.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot147.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base146.i, i64 %3
  %list_value_base148.i = load ptr, ptr %list_value_base_slot147.i, align 8
  %4 = sext i32 %list_len123.i to i64
  %list_value_ptr149.i = getelementptr inbounds double, ptr %list_value_base148.i, i64 %4
  %list_tag_base_slot_base150.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot151.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base150.i, i64 %3
  %list_tag_base152.i = load ptr, ptr %list_tag_base_slot151.i, align 8
  %list_tag_ptr153.i = getelementptr inbounds i32, ptr %list_tag_base152.i, i64 %4
  store double 3.000000e+00, ptr %list_value_ptr149.i, align 8
  store i32 0, ptr %list_tag_ptr153.i, align 4
  %list_len_inc154.i = add i32 %list_len123.i, 1
  store i32 %list_len_inc154.i, ptr %list_length_ptr122.i, align 4
  %list_length_ptr_base156.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr157.i = getelementptr inbounds i32, ptr %list_length_ptr_base156.i, i64 %3
  %list_len158.i = load i32, ptr %list_length_ptr157.i, align 4
  %list_capacity_ptr_base160.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr161.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base160.i, i64 %3
  %list_capacity162.i = load i32, ptr %list_capacity_ptr161.i, align 4
  %list_needs_growth163.not.i = icmp ult i32 %list_len158.i, %list_capacity162.i
  br i1 %list_needs_growth163.not.i, label %list_grow_after165.i, label %list_grow164.i

list_grow164.i:                                   ; preds = %list_grow_after130.i
  %list_capacity_doubled166.i = shl i32 %list_capacity162.i, 1
  %list_required_capacity167.i = add i32 %list_len158.i, 1
  %list_new_capacity169.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled166.i, i32 %list_required_capacity167.i)
  %list_value_bytes170.i = shl i32 %list_new_capacity169.i, 3
  %list_tag_bytes171.i = shl i32 %list_new_capacity169.i, 2
  %old_list_values176.i = load ptr, ptr %list_value_base_slot147.i, align 8
  %old_list_tags177.i = load ptr, ptr %list_tag_base_slot151.i, align 8
  %new_list_values178.i = tail call ptr @realloc(ptr %old_list_values176.i, i32 %list_value_bytes170.i)
  %new_list_tags179.i = tail call ptr @realloc(ptr %old_list_tags177.i, i32 %list_tag_bytes171.i)
  store ptr %new_list_values178.i, ptr %list_value_base_slot147.i, align 8
  store ptr %new_list_tags179.i, ptr %list_tag_base_slot151.i, align 8
  store i32 %list_new_capacity169.i, ptr %list_capacity_ptr161.i, align 4
  br label %list_grow_after165.i

list_grow_after165.i:                             ; preds = %list_grow164.i, %list_grow_after130.i
  %list_value_base_slot_base181.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot182.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base181.i, i64 %3
  %list_value_base183.i = load ptr, ptr %list_value_base_slot182.i, align 8
  %5 = sext i32 %list_len158.i to i64
  %list_value_ptr184.i = getelementptr inbounds double, ptr %list_value_base183.i, i64 %5
  %list_tag_base_slot_base185.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot186.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base185.i, i64 %3
  %list_tag_base187.i = load ptr, ptr %list_tag_base_slot186.i, align 8
  %list_tag_ptr188.i = getelementptr inbounds i32, ptr %list_tag_base187.i, i64 %5
  store double 4.000000e+00, ptr %list_value_ptr184.i, align 8
  store i32 0, ptr %list_tag_ptr188.i, align 4
  %list_len_inc189.i = add i32 %list_len158.i, 1
  store i32 %list_len_inc189.i, ptr %list_length_ptr157.i, align 4
  %list_id214.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id215.i = add i32 %list_id214.i, 1
  store i32 %next_list_id215.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity216.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth217.not.i = icmp ult i32 %list_id214.i, %list_table_capacity216.i
  br i1 %list_table_needs_growth217.not.i, label %list_table_grow_after219.i, label %list_table_grow218.i

list_table_grow218.i:                             ; preds = %list_grow_after165.i
  %list_table_is_empty220.i = icmp eq i32 %list_table_capacity216.i, 0
  %list_table_doubled221.i = shl i32 %list_table_capacity216.i, 1
  %list_table_new_capacity222.i = select i1 %list_table_is_empty220.i, i32 256, i32 %list_table_doubled221.i
  %list_table_ptr_bytes223.i = shl i32 %list_table_new_capacity222.i, 3
  %list_table_i32_bytes224.i = shl i32 %list_table_new_capacity222.i, 2
  %list_table_new226.i = tail call ptr @realloc(ptr %list_value_base_slot_base181.i, i32 %list_table_ptr_bytes223.i)
  store ptr %list_table_new226.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old227.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new228.i = tail call ptr @realloc(ptr %list_table_old227.i, i32 %list_table_ptr_bytes223.i)
  store ptr %list_table_new228.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old229.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new230.i = tail call ptr @realloc(ptr %list_table_old229.i, i32 %list_table_i32_bytes224.i)
  store ptr %list_table_new230.i, ptr @pyib_list_lengths, align 8
  %list_table_old231.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new232.i = tail call ptr @realloc(ptr %list_table_old231.i, i32 %list_table_i32_bytes224.i)
  store ptr %list_table_new232.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity222.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after219.i

list_table_grow_after219.i:                       ; preds = %list_table_grow218.i, %list_grow_after165.i
  %list_length_ptr_base233.i = load ptr, ptr @pyib_list_lengths, align 8
  %6 = sext i32 %list_id214.i to i64
  %list_length_ptr234.i = getelementptr inbounds i32, ptr %list_length_ptr_base233.i, i64 %6
  store i32 0, ptr %list_length_ptr234.i, align 4
  %list_capacity_ptr_base235.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr236.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base235.i, i64 %6
  store i32 8, ptr %list_capacity_ptr236.i, align 4
  %list_values_alloc237.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc238.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base239.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot240.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base239.i, i64 %6
  %list_tag_base_slot_base241.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot242.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base241.i, i64 %6
  store ptr %list_values_alloc237.i, ptr %list_value_base_slot240.i, align 8
  store ptr %list_tags_alloc238.i, ptr %list_tag_base_slot242.i, align 8
  %seq_id_f64243.i = uitofp i32 %list_id214.i to double
  %list_length_ptr_base245.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr246.i = getelementptr inbounds i32, ptr %list_length_ptr_base245.i, i64 %6
  %list_len247.i = load i32, ptr %list_length_ptr246.i, align 4
  %list_capacity_ptr_base249.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr250.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base249.i, i64 %6
  %list_capacity251.i = load i32, ptr %list_capacity_ptr250.i, align 4
  %list_needs_growth252.not.i = icmp ult i32 %list_len247.i, %list_capacity251.i
  br i1 %list_needs_growth252.not.i, label %list_grow_after254.i, label %list_grow253.i

list_grow253.i:                                   ; preds = %list_table_grow_after219.i
  %list_capacity_doubled255.i = shl i32 %list_capacity251.i, 1
  %list_required_capacity256.i = add i32 %list_len247.i, 1
  %list_new_capacity258.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled255.i, i32 %list_required_capacity256.i)
  %list_value_bytes259.i = shl i32 %list_new_capacity258.i, 3
  %list_tag_bytes260.i = shl i32 %list_new_capacity258.i, 2
  %old_list_values265.i = load ptr, ptr %list_value_base_slot240.i, align 8
  %new_list_values267.i = tail call ptr @realloc(ptr %old_list_values265.i, i32 %list_value_bytes259.i)
  %new_list_tags268.i = tail call ptr @realloc(ptr %list_tags_alloc238.i, i32 %list_tag_bytes260.i)
  store ptr %new_list_values267.i, ptr %list_value_base_slot240.i, align 8
  store ptr %new_list_tags268.i, ptr %list_tag_base_slot242.i, align 8
  store i32 %list_new_capacity258.i, ptr %list_capacity_ptr250.i, align 4
  br label %list_grow_after254.i

list_grow_after254.i:                             ; preds = %list_grow253.i, %list_table_grow_after219.i
  %list_value_base_slot_base270.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot271.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base270.i, i64 %6
  %list_value_base272.i = load ptr, ptr %list_value_base_slot271.i, align 8
  %7 = sext i32 %list_len247.i to i64
  %list_value_ptr273.i = getelementptr inbounds double, ptr %list_value_base272.i, i64 %7
  %list_tag_base_slot_base274.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot275.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base274.i, i64 %6
  %list_tag_base276.i = load ptr, ptr %list_tag_base_slot275.i, align 8
  %list_tag_ptr277.i = getelementptr inbounds i32, ptr %list_tag_base276.i, i64 %7
  store double 5.000000e+00, ptr %list_value_ptr273.i, align 8
  store i32 0, ptr %list_tag_ptr277.i, align 4
  %list_len_inc278.i = add i32 %list_len247.i, 1
  store i32 %list_len_inc278.i, ptr %list_length_ptr246.i, align 4
  %list_length_ptr_base280.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr281.i = getelementptr inbounds i32, ptr %list_length_ptr_base280.i, i64 %6
  %list_len282.i = load i32, ptr %list_length_ptr281.i, align 4
  %list_capacity_ptr_base284.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr285.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base284.i, i64 %6
  %list_capacity286.i = load i32, ptr %list_capacity_ptr285.i, align 4
  %list_needs_growth287.not.i = icmp ult i32 %list_len282.i, %list_capacity286.i
  br i1 %list_needs_growth287.not.i, label %list_grow_after289.i, label %list_grow288.i

list_grow288.i:                                   ; preds = %list_grow_after254.i
  %list_capacity_doubled290.i = shl i32 %list_capacity286.i, 1
  %list_required_capacity291.i = add i32 %list_len282.i, 1
  %list_new_capacity293.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled290.i, i32 %list_required_capacity291.i)
  %list_value_bytes294.i = shl i32 %list_new_capacity293.i, 3
  %list_tag_bytes295.i = shl i32 %list_new_capacity293.i, 2
  %old_list_values300.i = load ptr, ptr %list_value_base_slot271.i, align 8
  %old_list_tags301.i = load ptr, ptr %list_tag_base_slot275.i, align 8
  %new_list_values302.i = tail call ptr @realloc(ptr %old_list_values300.i, i32 %list_value_bytes294.i)
  %new_list_tags303.i = tail call ptr @realloc(ptr %old_list_tags301.i, i32 %list_tag_bytes295.i)
  store ptr %new_list_values302.i, ptr %list_value_base_slot271.i, align 8
  store ptr %new_list_tags303.i, ptr %list_tag_base_slot275.i, align 8
  store i32 %list_new_capacity293.i, ptr %list_capacity_ptr285.i, align 4
  br label %list_grow_after289.i

list_grow_after289.i:                             ; preds = %list_grow288.i, %list_grow_after254.i
  %list_value_base_slot_base305.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot306.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base305.i, i64 %6
  %list_value_base307.i = load ptr, ptr %list_value_base_slot306.i, align 8
  %8 = sext i32 %list_len282.i to i64
  %list_value_ptr308.i = getelementptr inbounds double, ptr %list_value_base307.i, i64 %8
  %list_tag_base_slot_base309.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot310.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base309.i, i64 %6
  %list_tag_base311.i = load ptr, ptr %list_tag_base_slot310.i, align 8
  %list_tag_ptr312.i = getelementptr inbounds i32, ptr %list_tag_base311.i, i64 %8
  store double 6.000000e+00, ptr %list_value_ptr308.i, align 8
  store i32 0, ptr %list_tag_ptr312.i, align 4
  %list_len_inc313.i = add i32 %list_len282.i, 1
  store i32 %list_len_inc313.i, ptr %list_length_ptr281.i, align 4
  %list_id336.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id337.i = add i32 %list_id336.i, 1
  store i32 %next_list_id337.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity338.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth339.not.i = icmp ult i32 %list_id336.i, %list_table_capacity338.i
  br i1 %list_table_needs_growth339.not.i, label %list_table_grow_after341.i, label %list_table_grow340.i

list_table_grow340.i:                             ; preds = %list_grow_after289.i
  %list_table_is_empty342.i = icmp eq i32 %list_table_capacity338.i, 0
  %list_table_doubled343.i = shl i32 %list_table_capacity338.i, 1
  %list_table_new_capacity344.i = select i1 %list_table_is_empty342.i, i32 256, i32 %list_table_doubled343.i
  %list_table_ptr_bytes345.i = shl i32 %list_table_new_capacity344.i, 3
  %list_table_i32_bytes346.i = shl i32 %list_table_new_capacity344.i, 2
  %list_table_new348.i = tail call ptr @realloc(ptr %list_value_base_slot_base305.i, i32 %list_table_ptr_bytes345.i)
  store ptr %list_table_new348.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old349.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new350.i = tail call ptr @realloc(ptr %list_table_old349.i, i32 %list_table_ptr_bytes345.i)
  store ptr %list_table_new350.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old351.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new352.i = tail call ptr @realloc(ptr %list_table_old351.i, i32 %list_table_i32_bytes346.i)
  store ptr %list_table_new352.i, ptr @pyib_list_lengths, align 8
  %list_table_old353.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new354.i = tail call ptr @realloc(ptr %list_table_old353.i, i32 %list_table_i32_bytes346.i)
  store ptr %list_table_new354.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity344.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after341.i

list_table_grow_after341.i:                       ; preds = %list_table_grow340.i, %list_grow_after289.i
  %list_length_ptr_base355.i = load ptr, ptr @pyib_list_lengths, align 8
  %9 = sext i32 %list_id336.i to i64
  %list_length_ptr356.i = getelementptr inbounds i32, ptr %list_length_ptr_base355.i, i64 %9
  store i32 0, ptr %list_length_ptr356.i, align 4
  %list_capacity_ptr_base357.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr358.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base357.i, i64 %9
  store i32 8, ptr %list_capacity_ptr358.i, align 4
  %list_values_alloc359.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc360.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base361.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot362.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base361.i, i64 %9
  %list_tag_base_slot_base363.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot364.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base363.i, i64 %9
  store ptr %list_values_alloc359.i, ptr %list_value_base_slot362.i, align 8
  store ptr %list_tags_alloc360.i, ptr %list_tag_base_slot364.i, align 8
  %list_length_ptr_base367.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr368.i = getelementptr inbounds i32, ptr %list_length_ptr_base367.i, i64 %9
  %list_len369.i = load i32, ptr %list_length_ptr368.i, align 4
  %list_capacity_ptr_base371.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr372.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base371.i, i64 %9
  %list_capacity373.i = load i32, ptr %list_capacity_ptr372.i, align 4
  %list_needs_growth374.not.i = icmp ult i32 %list_len369.i, %list_capacity373.i
  br i1 %list_needs_growth374.not.i, label %list_grow_after376.i, label %list_grow375.i

list_grow375.i:                                   ; preds = %list_table_grow_after341.i
  %list_capacity_doubled377.i = shl i32 %list_capacity373.i, 1
  %list_required_capacity378.i = add i32 %list_len369.i, 1
  %list_new_capacity380.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled377.i, i32 %list_required_capacity378.i)
  %list_value_bytes381.i = shl i32 %list_new_capacity380.i, 3
  %list_tag_bytes382.i = shl i32 %list_new_capacity380.i, 2
  %old_list_values387.i = load ptr, ptr %list_value_base_slot362.i, align 8
  %new_list_values389.i = tail call ptr @realloc(ptr %old_list_values387.i, i32 %list_value_bytes381.i)
  %new_list_tags390.i = tail call ptr @realloc(ptr %list_tags_alloc360.i, i32 %list_tag_bytes382.i)
  store ptr %new_list_values389.i, ptr %list_value_base_slot362.i, align 8
  store ptr %new_list_tags390.i, ptr %list_tag_base_slot364.i, align 8
  store i32 %list_new_capacity380.i, ptr %list_capacity_ptr372.i, align 4
  br label %list_grow_after376.i

list_grow_after376.i:                             ; preds = %list_grow375.i, %list_table_grow_after341.i
  %list_value_base_slot_base392.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot393.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base392.i, i64 %9
  %list_value_base394.i = load ptr, ptr %list_value_base_slot393.i, align 8
  %10 = sext i32 %list_len369.i to i64
  %list_value_ptr395.i = getelementptr inbounds double, ptr %list_value_base394.i, i64 %10
  %list_tag_base_slot_base396.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot397.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base396.i, i64 %9
  %list_tag_base398.i = load ptr, ptr %list_tag_base_slot397.i, align 8
  %list_tag_ptr399.i = getelementptr inbounds i32, ptr %list_tag_base398.i, i64 %10
  store double %seq_id_f64.i, ptr %list_value_ptr395.i, align 8
  store i32 5, ptr %list_tag_ptr399.i, align 4
  %list_len_inc400.i = add i32 %list_len369.i, 1
  store i32 %list_len_inc400.i, ptr %list_length_ptr368.i, align 4
  %list_length_ptr_base402.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr403.i = getelementptr inbounds i32, ptr %list_length_ptr_base402.i, i64 %9
  %list_len404.i = load i32, ptr %list_length_ptr403.i, align 4
  %list_capacity_ptr_base406.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr407.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base406.i, i64 %9
  %list_capacity408.i = load i32, ptr %list_capacity_ptr407.i, align 4
  %list_needs_growth409.not.i = icmp ult i32 %list_len404.i, %list_capacity408.i
  br i1 %list_needs_growth409.not.i, label %list_grow_after411.i, label %list_grow410.i

list_grow410.i:                                   ; preds = %list_grow_after376.i
  %list_capacity_doubled412.i = shl i32 %list_capacity408.i, 1
  %list_required_capacity413.i = add i32 %list_len404.i, 1
  %list_new_capacity415.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled412.i, i32 %list_required_capacity413.i)
  %list_value_bytes416.i = shl i32 %list_new_capacity415.i, 3
  %list_tag_bytes417.i = shl i32 %list_new_capacity415.i, 2
  %old_list_values422.i = load ptr, ptr %list_value_base_slot393.i, align 8
  %old_list_tags423.i = load ptr, ptr %list_tag_base_slot397.i, align 8
  %new_list_values424.i = tail call ptr @realloc(ptr %old_list_values422.i, i32 %list_value_bytes416.i)
  %new_list_tags425.i = tail call ptr @realloc(ptr %old_list_tags423.i, i32 %list_tag_bytes417.i)
  store ptr %new_list_values424.i, ptr %list_value_base_slot393.i, align 8
  store ptr %new_list_tags425.i, ptr %list_tag_base_slot397.i, align 8
  store i32 %list_new_capacity415.i, ptr %list_capacity_ptr407.i, align 4
  br label %list_grow_after411.i

list_grow_after411.i:                             ; preds = %list_grow410.i, %list_grow_after376.i
  %list_value_base_slot_base427.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot428.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base427.i, i64 %9
  %list_value_base429.i = load ptr, ptr %list_value_base_slot428.i, align 8
  %11 = sext i32 %list_len404.i to i64
  %list_value_ptr430.i = getelementptr inbounds double, ptr %list_value_base429.i, i64 %11
  %list_tag_base_slot_base431.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot432.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base431.i, i64 %9
  %list_tag_base433.i = load ptr, ptr %list_tag_base_slot432.i, align 8
  %list_tag_ptr434.i = getelementptr inbounds i32, ptr %list_tag_base433.i, i64 %11
  store double %seq_id_f64119.i, ptr %list_value_ptr430.i, align 8
  store i32 5, ptr %list_tag_ptr434.i, align 4
  %list_len_inc435.i = add i32 %list_len404.i, 1
  store i32 %list_len_inc435.i, ptr %list_length_ptr403.i, align 4
  %list_length_ptr_base437.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr438.i = getelementptr inbounds i32, ptr %list_length_ptr_base437.i, i64 %9
  %list_len439.i = load i32, ptr %list_length_ptr438.i, align 4
  %list_capacity_ptr_base441.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr442.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base441.i, i64 %9
  %list_capacity443.i = load i32, ptr %list_capacity_ptr442.i, align 4
  %list_needs_growth444.not.i = icmp ult i32 %list_len439.i, %list_capacity443.i
  br i1 %list_needs_growth444.not.i, label %list_grow_after446.i, label %list_grow445.i

list_grow445.i:                                   ; preds = %list_grow_after411.i
  %list_capacity_doubled447.i = shl i32 %list_capacity443.i, 1
  %list_required_capacity448.i = add i32 %list_len439.i, 1
  %list_new_capacity450.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled447.i, i32 %list_required_capacity448.i)
  %list_value_bytes451.i = shl i32 %list_new_capacity450.i, 3
  %list_tag_bytes452.i = shl i32 %list_new_capacity450.i, 2
  %old_list_values457.i = load ptr, ptr %list_value_base_slot428.i, align 8
  %old_list_tags458.i = load ptr, ptr %list_tag_base_slot432.i, align 8
  %new_list_values459.i = tail call ptr @realloc(ptr %old_list_values457.i, i32 %list_value_bytes451.i)
  %new_list_tags460.i = tail call ptr @realloc(ptr %old_list_tags458.i, i32 %list_tag_bytes452.i)
  store ptr %new_list_values459.i, ptr %list_value_base_slot428.i, align 8
  store ptr %new_list_tags460.i, ptr %list_tag_base_slot432.i, align 8
  store i32 %list_new_capacity450.i, ptr %list_capacity_ptr442.i, align 4
  br label %list_grow_after446.i

list_grow_after446.i:                             ; preds = %list_grow445.i, %list_grow_after411.i
  %list_value_base_slot_base462.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot463.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base462.i, i64 %9
  %list_value_base464.i = load ptr, ptr %list_value_base_slot463.i, align 8
  %12 = sext i32 %list_len439.i to i64
  %list_value_ptr465.i = getelementptr inbounds double, ptr %list_value_base464.i, i64 %12
  %list_tag_base_slot_base466.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot467.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base466.i, i64 %9
  %list_tag_base468.i = load ptr, ptr %list_tag_base_slot467.i, align 8
  %list_tag_ptr469.i = getelementptr inbounds i32, ptr %list_tag_base468.i, i64 %12
  store double %seq_id_f64243.i, ptr %list_value_ptr465.i, align 8
  store i32 5, ptr %list_tag_ptr469.i, align 4
  %list_len_inc470.i = add i32 %list_len439.i, 1
  store i32 %list_len_inc470.i, ptr %list_length_ptr438.i, align 4
  %list_value_base503.i = load ptr, ptr %list_value_base_slot463.i, align 8
  %list_value.i = load double, ptr %list_value_base503.i, align 8
  %list_load_id531.i = fptoui double %list_value.i to i32
  %13 = sext i32 %list_load_id531.i to i64
  %list_value_base_slot533.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base462.i, i64 %13
  %list_value_base534.i = load ptr, ptr %list_value_base_slot533.i, align 8
  %list_value_ptr535.i = getelementptr inbounds nuw i8, ptr %list_value_base534.i, i64 8
  %list_tag_base_slot537.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base466.i, i64 %13
  %list_tag_base538.i = load ptr, ptr %list_tag_base_slot537.i, align 8
  %list_tag_ptr539.i = getelementptr inbounds nuw i8, ptr %list_tag_base538.i, i64 4
  %list_value540.i = load double, ptr %list_value_ptr535.i, align 8
  %list_tag541.i = load i32, ptr %list_tag_ptr539.i, align 4
  switch i32 %list_tag541.i, label %print_number.i [
    i32 1, label %print_bool.i
    i32 5, label %print_list.i
    i32 7, label %print_tuple.i
    i32 6, label %print_dict.i
    i32 4, label %print_after.i
  ]

print_bool.i:                                     ; preds = %list_grow_after446.i
  %bool_true.i = fcmp ueq double %list_value540.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_list.i:                                     ; preds = %list_grow_after446.i
  %putchar1440.i = tail call i32 @putchar(i32 91)
  %list_len_id.i = fptoui double %list_value540.i to i32
  %list_length_ptr_base552.i = load ptr, ptr @pyib_list_lengths, align 8
  %14 = sext i32 %list_len_id.i to i64
  %list_length_ptr553.i = getelementptr inbounds i32, ptr %list_length_ptr_base552.i, i64 %14
  %list_len554.i = load i32, ptr %list_length_ptr553.i, align 4
  %print_list_keep_going1473.not.i = icmp eq i32 %list_len554.i, 0
  br i1 %print_list_keep_going1473.not.i, label %print_list_after.i, label %print_list_value.peel.i

print_list_value.peel.i:                          ; preds = %print_list.i
  %list_value_base_slot_base557.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot558.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base557.peel.i, i64 %14
  %list_value_base559.peel.i = load ptr, ptr %list_value_base_slot558.peel.i, align 8
  %list_value565.peel.i = load double, ptr %list_value_base559.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value565.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len554.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_tuple.i:                                    ; preds = %list_grow_after446.i
  %putchar1438.i = tail call i32 @putchar(i32 40)
  %list_len_id568.i = fptoui double %list_value540.i to i32
  %list_length_ptr_base569.i = load ptr, ptr @pyib_list_lengths, align 8
  %15 = sext i32 %list_len_id568.i to i64
  %list_length_ptr570.i = getelementptr inbounds i32, ptr %list_length_ptr_base569.i, i64 %15
  %list_len571.i = load i32, ptr %list_length_ptr570.i, align 4
  %cond.i = icmp eq i32 %list_len571.i, 0
  br i1 %cond.i, label %print_tuple_close.i, label %print_list_value581.peel.i

print_list_value581.peel.i:                       ; preds = %print_tuple.i
  %list_value_base_slot_base584.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot585.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base584.peel.i, i64 %15
  %list_value_base586.peel.i = load ptr, ptr %list_value_base_slot585.peel.i, align 8
  %list_value592.peel.i = load double, ptr %list_value_base586.peel.i, align 8
  %print_inline_number_call594.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value592.peel.i)
  %cond1496.i = icmp eq i32 %list_len571.i, 1
  br i1 %cond1496.i, label %print_tuple_single_comma.i, label %print_list_body574.i

print_dict.i:                                     ; preds = %list_grow_after446.i
  %putchar.i = tail call i32 @putchar(i32 123)
  unreachable

print_number.i:                                   ; preds = %list_grow_after446.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.42, double %list_value540.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_tuple_close.i, %print_list_after.i, %print_false.i, %print_true.i, %print_number.i, %list_grow_after446.i
  %list_value_base_slot_base636.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot637.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base636.i, i64 %9
  %list_value_base638.i = load ptr, ptr %list_value_base_slot637.i, align 8
  %list_value_ptr639.i = getelementptr inbounds nuw i8, ptr %list_value_base638.i, i64 16
  %list_tag_base_slot_base640.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_value644.i = load double, ptr %list_value_ptr639.i, align 8
  %list_load_id673.i = fptoui double %list_value644.i to i32
  %16 = sext i32 %list_load_id673.i to i64
  %list_value_base_slot675.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base636.i, i64 %16
  %list_value_base676.i = load ptr, ptr %list_value_base_slot675.i, align 8
  %list_tag_base_slot679.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base640.i, i64 %16
  %list_tag_base680.i = load ptr, ptr %list_tag_base_slot679.i, align 8
  %list_value682.i = load double, ptr %list_value_base676.i, align 8
  %list_tag683.i = load i32, ptr %list_tag_base680.i, align 4
  switch i32 %list_tag683.i, label %print_number701.i [
    i32 1, label %print_bool696.i
    i32 5, label %print_list698.i
    i32 7, label %print_tuple699.i
    i32 6, label %print_dict700.i
    i32 4, label %print_after702.i
  ]

print_true.i:                                     ; preds = %print_bool.i
  %puts1444.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.53)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts1443.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.52)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_value.peel.i, %print_list_body.i
  %storemerge14411474.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_value.peel.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base_slot_base557.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot558.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base557.i, i64 %14
  %list_value_base559.i = load ptr, ptr %list_value_base_slot558.i, align 8
  %17 = sext i32 %storemerge14411474.i to i64
  %list_value_ptr560.i = getelementptr inbounds double, ptr %list_value_base559.i, i64 %17
  %list_value565.i = load double, ptr %list_value_ptr560.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value565.i)
  %print_list_next.i = add nuw i32 %storemerge14411474.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len554.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_value.peel.i, %print_list.i
  %puts1442.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.51)
  br label %print_after.i

print_list_body574.i:                             ; preds = %print_list_value581.peel.i, %print_list_body574.i
  %storemerge1472.i = phi i32 [ %print_list_next596.i, %print_list_body574.i ], [ 1, %print_list_value581.peel.i ]
  %print_list_comma_call582.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base_slot_base584.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot585.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base584.i, i64 %15
  %list_value_base586.i = load ptr, ptr %list_value_base_slot585.i, align 8
  %18 = sext i32 %storemerge1472.i to i64
  %list_value_ptr587.i = getelementptr inbounds double, ptr %list_value_base586.i, i64 %18
  %list_value592.i = load double, ptr %list_value_ptr587.i, align 8
  %print_inline_number_call594.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value592.i)
  %print_list_next596.i = add nuw i32 %storemerge1472.i, 1
  %print_list_keep_going577.i = icmp ult i32 %print_list_next596.i, %list_len571.i
  br i1 %print_list_keep_going577.i, label %print_list_body574.i, label %print_tuple_close.i, !llvm.loop !2

print_tuple_single_comma.i:                       ; preds = %print_list_value581.peel.i
  %putchar1439.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close.i

print_tuple_close.i:                              ; preds = %print_list_body574.i, %print_tuple_single_comma.i, %print_tuple.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.50)
  br label %print_after.i

print_bool696.i:                                  ; preds = %print_after.i
  %bool_true712.i = fcmp ueq double %list_value682.i, 0.000000e+00
  br i1 %bool_true712.i, label %print_false714.i, label %print_true713.i

print_list698.i:                                  ; preds = %print_after.i
  %putchar1450.i = tail call i32 @putchar(i32 91)
  %list_len_id720.i = fptoui double %list_value682.i to i32
  %list_length_ptr_base721.i = load ptr, ptr @pyib_list_lengths, align 8
  %19 = sext i32 %list_len_id720.i to i64
  %list_length_ptr722.i = getelementptr inbounds i32, ptr %list_length_ptr_base721.i, i64 %19
  %list_len723.i = load i32, ptr %list_length_ptr722.i, align 4
  %print_list_keep_going7291477.not.i = icmp eq i32 %list_len723.i, 0
  br i1 %print_list_keep_going7291477.not.i, label %print_list_after727.i, label %print_list_value733.peel.i

print_list_value733.peel.i:                       ; preds = %print_list698.i
  %list_value_base_slot_base736.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot737.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base736.peel.i, i64 %19
  %list_value_base738.peel.i = load ptr, ptr %list_value_base_slot737.peel.i, align 8
  %list_value744.peel.i = load double, ptr %list_value_base738.peel.i, align 8
  %print_inline_number_call746.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value744.peel.i)
  %print_list_keep_going729.peel.not.i = icmp eq i32 %list_len723.i, 1
  br i1 %print_list_keep_going729.peel.not.i, label %print_list_after727.i, label %print_list_body726.i

print_tuple699.i:                                 ; preds = %print_after.i
  %putchar1446.i = tail call i32 @putchar(i32 40)
  %list_len_id751.i = fptoui double %list_value682.i to i32
  %list_length_ptr_base752.i = load ptr, ptr @pyib_list_lengths, align 8
  %20 = sext i32 %list_len_id751.i to i64
  %list_length_ptr753.i = getelementptr inbounds i32, ptr %list_length_ptr_base752.i, i64 %20
  %list_len754.i = load i32, ptr %list_length_ptr753.i, align 4
  %cond1497.i = icmp eq i32 %list_len754.i, 0
  br i1 %cond1497.i, label %print_tuple_close781.i, label %print_list_value764.peel.i

print_list_value764.peel.i:                       ; preds = %print_tuple699.i
  %list_value_base_slot_base767.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot768.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base767.peel.i, i64 %20
  %list_value_base769.peel.i = load ptr, ptr %list_value_base_slot768.peel.i, align 8
  %list_value775.peel.i = load double, ptr %list_value_base769.peel.i, align 8
  %print_inline_number_call777.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value775.peel.i)
  %cond1498.i = icmp eq i32 %list_len754.i, 1
  br i1 %cond1498.i, label %print_tuple_single_comma780.i, label %print_list_body757.i

print_dict700.i:                                  ; preds = %print_after.i
  %putchar1445.i = tail call i32 @putchar(i32 123)
  unreachable

print_number701.i:                                ; preds = %print_after.i
  %print_number_call828.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.42, double %list_value682.i)
  br label %print_after702.i

print_after702.i:                                 ; preds = %print_tuple_close781.i, %print_list_after727.i, %print_false714.i, %print_true713.i, %print_number701.i, %print_after.i
  %list_id839.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id840.i = add i32 %list_id839.i, 1
  store i32 %next_list_id840.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity841.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth842.not.i = icmp ult i32 %list_id839.i, %list_table_capacity841.i
  br i1 %list_table_needs_growth842.not.i, label %list_table_grow_after844.i, label %list_table_grow843.i

print_true713.i:                                  ; preds = %print_bool696.i
  %puts1454.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.53)
  br label %print_after702.i

print_false714.i:                                 ; preds = %print_bool696.i
  %puts1453.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.52)
  br label %print_after702.i

print_list_body726.i:                             ; preds = %print_list_value733.peel.i, %print_list_body726.i
  %storemerge14511478.i = phi i32 [ %print_list_next748.i, %print_list_body726.i ], [ 1, %print_list_value733.peel.i ]
  %print_list_comma_call734.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base_slot_base736.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot737.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base736.i, i64 %19
  %list_value_base738.i = load ptr, ptr %list_value_base_slot737.i, align 8
  %21 = sext i32 %storemerge14511478.i to i64
  %list_value_ptr739.i = getelementptr inbounds double, ptr %list_value_base738.i, i64 %21
  %list_value744.i = load double, ptr %list_value_ptr739.i, align 8
  %print_inline_number_call746.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value744.i)
  %print_list_next748.i = add nuw i32 %storemerge14511478.i, 1
  %print_list_keep_going729.i = icmp ult i32 %print_list_next748.i, %list_len723.i
  br i1 %print_list_keep_going729.i, label %print_list_body726.i, label %print_list_after727.i, !llvm.loop !3

print_list_after727.i:                            ; preds = %print_list_body726.i, %print_list_value733.peel.i, %print_list698.i
  %puts1452.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.51)
  br label %print_after702.i

print_list_body757.i:                             ; preds = %print_list_value764.peel.i, %print_list_body757.i
  %storemerge14471476.i = phi i32 [ %print_list_next779.i, %print_list_body757.i ], [ 1, %print_list_value764.peel.i ]
  %print_list_comma_call765.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base_slot_base767.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot768.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base767.i, i64 %20
  %list_value_base769.i = load ptr, ptr %list_value_base_slot768.i, align 8
  %22 = sext i32 %storemerge14471476.i to i64
  %list_value_ptr770.i = getelementptr inbounds double, ptr %list_value_base769.i, i64 %22
  %list_value775.i = load double, ptr %list_value_ptr770.i, align 8
  %print_inline_number_call777.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value775.i)
  %print_list_next779.i = add nuw i32 %storemerge14471476.i, 1
  %print_list_keep_going760.i = icmp ult i32 %print_list_next779.i, %list_len754.i
  br i1 %print_list_keep_going760.i, label %print_list_body757.i, label %print_tuple_close781.i, !llvm.loop !4

print_tuple_single_comma780.i:                    ; preds = %print_list_value764.peel.i
  %putchar1448.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close781.i

print_tuple_close781.i:                           ; preds = %print_list_body757.i, %print_tuple_single_comma780.i, %print_tuple699.i
  %puts1449.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.50)
  br label %print_after702.i

list_table_grow843.i:                             ; preds = %print_after702.i
  %list_table_is_empty845.i = icmp eq i32 %list_table_capacity841.i, 0
  %list_table_doubled846.i = shl i32 %list_table_capacity841.i, 1
  %list_table_new_capacity847.i = select i1 %list_table_is_empty845.i, i32 256, i32 %list_table_doubled846.i
  %list_table_ptr_bytes848.i = shl i32 %list_table_new_capacity847.i, 3
  %list_table_i32_bytes849.i = shl i32 %list_table_new_capacity847.i, 2
  %list_table_old850.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new851.i = tail call ptr @realloc(ptr %list_table_old850.i, i32 %list_table_ptr_bytes848.i)
  store ptr %list_table_new851.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old852.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new853.i = tail call ptr @realloc(ptr %list_table_old852.i, i32 %list_table_ptr_bytes848.i)
  store ptr %list_table_new853.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old854.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new855.i = tail call ptr @realloc(ptr %list_table_old854.i, i32 %list_table_i32_bytes849.i)
  store ptr %list_table_new855.i, ptr @pyib_list_lengths, align 8
  %list_table_old856.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new857.i = tail call ptr @realloc(ptr %list_table_old856.i, i32 %list_table_i32_bytes849.i)
  store ptr %list_table_new857.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity847.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after844.i

list_table_grow_after844.i:                       ; preds = %list_table_grow843.i, %print_after702.i
  %list_length_ptr_base858.i = load ptr, ptr @pyib_list_lengths, align 8
  %23 = sext i32 %list_id839.i to i64
  %list_length_ptr859.i = getelementptr inbounds i32, ptr %list_length_ptr_base858.i, i64 %23
  store i32 0, ptr %list_length_ptr859.i, align 4
  %list_capacity_ptr_base860.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr861.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base860.i, i64 %23
  store i32 8, ptr %list_capacity_ptr861.i, align 4
  %list_values_alloc862.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc863.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base864.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot865.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base864.i, i64 %23
  %list_tag_base_slot_base866.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot867.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base866.i, i64 %23
  store ptr %list_values_alloc862.i, ptr %list_value_base_slot865.i, align 8
  store ptr %list_tags_alloc863.i, ptr %list_tag_base_slot867.i, align 8
  %list_length_ptr_base892.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr893.i = getelementptr inbounds i32, ptr %list_length_ptr_base892.i, i64 %9
  %list_len894.i = load i32, ptr %list_length_ptr893.i, align 4
  %list_iter_len_f64.i = uitofp i32 %list_len894.i to double
  %iter_has_next_pos1480.not.i = icmp eq i32 %list_len894.i, 0
  br i1 %iter_has_next_pos1480.not.i, label %b90.i, label %for62_yield.i

for62_yield.i:                                    ; preds = %list_table_grow_after844.i, %list_grow_after1076.i
  %iter_next14791481.i = phi double [ %iter_next.i, %list_grow_after1076.i ], [ 0.000000e+00, %list_table_grow_after844.i ]
  %iter_next.i = fadd double %iter_next14791481.i, 1.000000e+00
  %list_iter_index.i = fptoui double %iter_next14791481.i to i32
  %list_value_base_slot_base910.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot911.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base910.i, i64 %9
  %list_value_base912.i = load ptr, ptr %list_value_base_slot911.i, align 8
  %24 = sext i32 %list_iter_index.i to i64
  %list_value_ptr913.i = getelementptr inbounds double, ptr %list_value_base912.i, i64 %24
  %list_value918.i = load double, ptr %list_value_ptr913.i, align 8
  %list_load_id975.i = fptoui double %list_value918.i to i32
  %25 = sext i32 %list_load_id975.i to i64
  %list_value_base_slot977.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base910.i, i64 %25
  %list_value_base978.i = load ptr, ptr %list_value_base_slot977.i, align 8
  %list_value984.i = load double, ptr %list_value_base978.i, align 8
  %list_value_ptr1025.i = getelementptr inbounds nuw i8, ptr %list_value_base978.i, i64 8
  %list_value1030.i = load double, ptr %list_value_ptr1025.i, align 8
  %fadd.i = fadd double %list_value984.i, %list_value1030.i
  %list_length_ptr_base1067.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1068.i = getelementptr inbounds i32, ptr %list_length_ptr_base1067.i, i64 %23
  %list_len1069.i = load i32, ptr %list_length_ptr1068.i, align 4
  %list_capacity_ptr_base1071.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1072.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1071.i, i64 %23
  %list_capacity1073.i = load i32, ptr %list_capacity_ptr1072.i, align 4
  %list_needs_growth1074.not.i = icmp ult i32 %list_len1069.i, %list_capacity1073.i
  br i1 %list_needs_growth1074.not.i, label %list_grow_after1076.i, label %list_grow1075.i

list_grow1075.i:                                  ; preds = %for62_yield.i
  %list_tag_base_slot_base980.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_capacity_doubled1077.i = shl i32 %list_capacity1073.i, 1
  %list_required_capacity1078.i = add i32 %list_len1069.i, 1
  %list_new_capacity1080.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1077.i, i32 %list_required_capacity1078.i)
  %list_value_bytes1081.i = shl i32 %list_new_capacity1080.i, 3
  %list_tag_bytes1082.i = shl i32 %list_new_capacity1080.i, 2
  %list_value_base_slot1084.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base910.i, i64 %23
  %list_tag_base_slot1086.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base980.i, i64 %23
  %old_list_values1087.i = load ptr, ptr %list_value_base_slot1084.i, align 8
  %old_list_tags1088.i = load ptr, ptr %list_tag_base_slot1086.i, align 8
  %new_list_values1089.i = tail call ptr @realloc(ptr %old_list_values1087.i, i32 %list_value_bytes1081.i)
  %new_list_tags1090.i = tail call ptr @realloc(ptr %old_list_tags1088.i, i32 %list_tag_bytes1082.i)
  store ptr %new_list_values1089.i, ptr %list_value_base_slot1084.i, align 8
  store ptr %new_list_tags1090.i, ptr %list_tag_base_slot1086.i, align 8
  store i32 %list_new_capacity1080.i, ptr %list_capacity_ptr1072.i, align 4
  br label %list_grow_after1076.i

list_grow_after1076.i:                            ; preds = %list_grow1075.i, %for62_yield.i
  %list_value_base_slot_base1092.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1093.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1092.i, i64 %23
  %list_value_base1094.i = load ptr, ptr %list_value_base_slot1093.i, align 8
  %26 = sext i32 %list_len1069.i to i64
  %list_value_ptr1095.i = getelementptr inbounds double, ptr %list_value_base1094.i, i64 %26
  %list_tag_base_slot_base1096.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1097.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1096.i, i64 %23
  %list_tag_base1098.i = load ptr, ptr %list_tag_base_slot1097.i, align 8
  %list_tag_ptr1099.i = getelementptr inbounds i32, ptr %list_tag_base1098.i, i64 %26
  store double %fadd.i, ptr %list_value_ptr1095.i, align 8
  store i32 0, ptr %list_tag_ptr1099.i, align 4
  %list_len_inc1100.i = add i32 %list_len1069.i, 1
  store i32 %list_len_inc1100.i, ptr %list_length_ptr1068.i, align 4
  %iter_has_next_pos.i = fcmp olt double %iter_next.i, %list_iter_len_f64.i
  br i1 %iter_has_next_pos.i, label %for62_yield.i, label %b90.i

for94_yield.i:                                    ; preds = %b90.i, %print_after1202.i
  %iter_next114914861488.i = phi double [ %iter_next1149.i, %print_after1202.i ], [ 0.000000e+00, %b90.i ]
  %iter_next1149.i = fadd double %iter_next114914861488.i, 1.000000e+00
  %list_iter_index1160.i = fptoui double %iter_next114914861488.i to i32
  %list_value_base_slot_base1162.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1163.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1162.i, i64 %23
  %list_value_base1164.i = load ptr, ptr %list_value_base_slot1163.i, align 8
  %27 = sext i32 %list_iter_index1160.i to i64
  %list_value_ptr1165.i = getelementptr inbounds double, ptr %list_value_base1164.i, i64 %27
  %list_tag_base_slot_base1166.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1167.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1166.i, i64 %23
  %list_tag_base1168.i = load ptr, ptr %list_tag_base_slot1167.i, align 8
  %list_tag_ptr1169.i = getelementptr inbounds i32, ptr %list_tag_base1168.i, i64 %27
  %list_value1170.i = load double, ptr %list_value_ptr1165.i, align 8
  %list_tag1171.i = load i32, ptr %list_tag_ptr1169.i, align 4
  switch i32 %list_tag1171.i, label %print_number1201.i [
    i32 1, label %print_bool1196.i
    i32 5, label %print_list1198.i
    i32 7, label %print_tuple1199.i
    i32 6, label %print_dict1200.i
    i32 4, label %print_after1202.i
  ]

print_bool1196.i:                                 ; preds = %for94_yield.i
  %bool_true1212.i = fcmp ueq double %list_value1170.i, 0.000000e+00
  br i1 %bool_true1212.i, label %print_false1214.i, label %print_true1213.i

print_list1198.i:                                 ; preds = %for94_yield.i
  %putchar1462.i = tail call i32 @putchar(i32 91)
  %list_len_id1220.i = fptoui double %list_value1170.i to i32
  %list_length_ptr_base1221.i = load ptr, ptr @pyib_list_lengths, align 8
  %28 = sext i32 %list_len_id1220.i to i64
  %list_length_ptr1222.i = getelementptr inbounds i32, ptr %list_length_ptr_base1221.i, i64 %28
  %list_len1223.i = load i32, ptr %list_length_ptr1222.i, align 4
  %print_list_keep_going12291484.not.i = icmp eq i32 %list_len1223.i, 0
  br i1 %print_list_keep_going12291484.not.i, label %print_list_after1227.i, label %print_list_value1233.peel.i

print_list_value1233.peel.i:                      ; preds = %print_list1198.i
  %list_value_base_slot_base1236.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1237.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1236.peel.i, i64 %28
  %list_value_base1238.peel.i = load ptr, ptr %list_value_base_slot1237.peel.i, align 8
  %list_value1244.peel.i = load double, ptr %list_value_base1238.peel.i, align 8
  %print_inline_number_call1246.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value1244.peel.i)
  %print_list_keep_going1229.peel.not.i = icmp eq i32 %list_len1223.i, 1
  br i1 %print_list_keep_going1229.peel.not.i, label %print_list_after1227.i, label %print_list_body1226.i

print_tuple1199.i:                                ; preds = %for94_yield.i
  %putchar1458.i = tail call i32 @putchar(i32 40)
  %list_len_id1251.i = fptoui double %list_value1170.i to i32
  %list_length_ptr_base1252.i = load ptr, ptr @pyib_list_lengths, align 8
  %29 = sext i32 %list_len_id1251.i to i64
  %list_length_ptr1253.i = getelementptr inbounds i32, ptr %list_length_ptr_base1252.i, i64 %29
  %list_len1254.i = load i32, ptr %list_length_ptr1253.i, align 4
  %cond1499.i = icmp eq i32 %list_len1254.i, 0
  br i1 %cond1499.i, label %print_tuple_close1281.i, label %print_list_value1264.peel.i

print_list_value1264.peel.i:                      ; preds = %print_tuple1199.i
  %list_value_base_slot_base1267.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1268.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1267.peel.i, i64 %29
  %list_value_base1269.peel.i = load ptr, ptr %list_value_base_slot1268.peel.i, align 8
  %list_value1275.peel.i = load double, ptr %list_value_base1269.peel.i, align 8
  %print_inline_number_call1277.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value1275.peel.i)
  %cond1500.i = icmp eq i32 %list_len1254.i, 1
  br i1 %cond1500.i, label %print_tuple_single_comma1280.i, label %print_list_body1257.i

print_dict1200.i:                                 ; preds = %for94_yield.i
  %putchar1457.i = tail call i32 @putchar(i32 123)
  unreachable

print_number1201.i:                               ; preds = %for94_yield.i
  %print_number_call1328.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.42, double %list_value1170.i)
  br label %print_after1202.i

print_after1202.i:                                ; preds = %print_tuple_close1281.i, %print_list_after1227.i, %print_false1214.i, %print_true1213.i, %print_number1201.i, %for94_yield.i
  %iter_has_next_pos1146.i = fcmp olt double %iter_next1149.i, %list_iter_len_f641127.i
  br i1 %iter_has_next_pos1146.i, label %for94_yield.i, label %py_main.exit

print_true1213.i:                                 ; preds = %print_bool1196.i
  %puts1466.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.53)
  br label %print_after1202.i

print_false1214.i:                                ; preds = %print_bool1196.i
  %puts1465.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.52)
  br label %print_after1202.i

print_list_body1226.i:                            ; preds = %print_list_value1233.peel.i, %print_list_body1226.i
  %storemerge14631485.i = phi i32 [ %print_list_next1248.i, %print_list_body1226.i ], [ 1, %print_list_value1233.peel.i ]
  %print_list_comma_call1234.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base_slot_base1236.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1237.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1236.i, i64 %28
  %list_value_base1238.i = load ptr, ptr %list_value_base_slot1237.i, align 8
  %30 = sext i32 %storemerge14631485.i to i64
  %list_value_ptr1239.i = getelementptr inbounds double, ptr %list_value_base1238.i, i64 %30
  %list_value1244.i = load double, ptr %list_value_ptr1239.i, align 8
  %print_inline_number_call1246.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value1244.i)
  %print_list_next1248.i = add nuw i32 %storemerge14631485.i, 1
  %print_list_keep_going1229.i = icmp ult i32 %print_list_next1248.i, %list_len1223.i
  br i1 %print_list_keep_going1229.i, label %print_list_body1226.i, label %print_list_after1227.i, !llvm.loop !5

print_list_after1227.i:                           ; preds = %print_list_body1226.i, %print_list_value1233.peel.i, %print_list1198.i
  %puts1464.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.51)
  br label %print_after1202.i

print_list_body1257.i:                            ; preds = %print_list_value1264.peel.i, %print_list_body1257.i
  %storemerge14591483.i = phi i32 [ %print_list_next1279.i, %print_list_body1257.i ], [ 1, %print_list_value1264.peel.i ]
  %print_list_comma_call1265.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.32)
  %list_value_base_slot_base1267.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1268.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1267.i, i64 %29
  %list_value_base1269.i = load ptr, ptr %list_value_base_slot1268.i, align 8
  %31 = sext i32 %storemerge14591483.i to i64
  %list_value_ptr1270.i = getelementptr inbounds double, ptr %list_value_base1269.i, i64 %31
  %list_value1275.i = load double, ptr %list_value_ptr1270.i, align 8
  %print_inline_number_call1277.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.33, double %list_value1275.i)
  %print_list_next1279.i = add nuw i32 %storemerge14591483.i, 1
  %print_list_keep_going1260.i = icmp ult i32 %print_list_next1279.i, %list_len1254.i
  br i1 %print_list_keep_going1260.i, label %print_list_body1257.i, label %print_tuple_close1281.i, !llvm.loop !6

print_tuple_single_comma1280.i:                   ; preds = %print_list_value1264.peel.i
  %putchar1460.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1281.i

print_tuple_close1281.i:                          ; preds = %print_list_body1257.i, %print_tuple_single_comma1280.i, %print_tuple1199.i
  %puts1461.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.50)
  br label %print_after1202.i

py_main.exit:                                     ; preds = %print_after1202.i, %b90.i
  ret i32 0
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #1

; Function Attrs: nofree nounwind
declare noundef i32 @putchar(i32 noundef) local_unnamed_addr #0

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
attributes #1 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.peeled.count", i32 1}
!2 = distinct !{!2, !1}
!3 = distinct !{!3, !1}
!4 = distinct !{!4, !1}
!5 = distinct !{!5, !1}
!6 = distinct !{!6, !1}
