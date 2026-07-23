; ModuleID = 'pyib'
source_filename = "pyib"

@pyib_list_value_ptrs = internal unnamed_addr global ptr null
@pyib_list_tag_ptrs = internal unnamed_addr global ptr null
@pyib_list_lengths = internal unnamed_addr global ptr null
@pyib_list_capacities = internal unnamed_addr global ptr null
@pyib_next_list_id = internal unnamed_addr global i32 0
@pyib_list_table_capacity = internal unnamed_addr global i32 0
@pyib_string_ptrs = internal unnamed_addr global ptr null
@pyib_string_lengths = internal unnamed_addr global ptr null
@list_comma.35 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.36 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@fmt_print.46 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@str.56 = private unnamed_addr constant [5 x i8] c"None\00", align 1
@str.57 = private unnamed_addr constant [2 x i8] c")\00", align 1
@str.58 = private unnamed_addr constant [2 x i8] c"]\00", align 1
@str.59 = private unnamed_addr constant [6 x i8] c"False\00", align 1
@str.60 = private unnamed_addr constant [5 x i8] c"True\00", align 1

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
  store ptr @str.60, ptr %string_ptrs_alloc, align 8
  store i32 4, ptr %string_lengths_alloc, align 4
  %string_init_ptr_slot1 = getelementptr inbounds ptr, ptr %string_ptrs_alloc, i64 1
  store ptr @str.59, ptr %string_init_ptr_slot1, align 8
  %string_init_len_slot2 = getelementptr inbounds i32, ptr %string_lengths_alloc, i64 1
  store i32 5, ptr %string_init_len_slot2, align 4
  %list_id.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id.i = add i32 %list_id.i, 1
  store i32 %next_list_id.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth.not.i = icmp ult i32 %list_id.i, %list_table_capacity.i
  br i1 %list_table_needs_growth.not.i, label %list_table_grow_after.i, label %list_table_grow.i

b202.i:                                           ; preds = %list_grow_after1083.i, %list_table_grow_after851.i
  %list_length_ptr_base1131.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1132.i = getelementptr inbounds i32, ptr %list_length_ptr_base1131.i, i64 %25
  %list_len1133.i = load i32, ptr %list_length_ptr1132.i, align 4
  %list_iter_len_f641134.i = uitofp i32 %list_len1133.i to double
  %iter_has_next_pos11531507.not.i = icmp eq i32 %list_len1133.i, 0
  br i1 %iter_has_next_pos11531507.not.i, label %py_main.exit, label %for206_yield.i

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
  %list_value_ptr535.i = getelementptr inbounds double, ptr %list_value_base534.i, i64 1
  %list_tag_base_slot537.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base466.i, i64 %13
  %list_tag_base538.i = load ptr, ptr %list_tag_base_slot537.i, align 8
  %list_tag_ptr539.i = getelementptr inbounds i32, ptr %list_tag_base538.i, i64 1
  %list_value540.i = load double, ptr %list_value_ptr535.i, align 8
  %list_tag541.i = load i32, ptr %list_tag_ptr539.i, align 4
  switch i32 %list_tag541.i, label %print_number.i [
    i32 1, label %print_bool.i
    i32 5, label %print_list.i
    i32 7, label %print_tuple.i
    i32 6, label %print_dict.i
    i32 4, label %print_string.i
    i32 10, label %print_none.i
  ]

print_bool.i:                                     ; preds = %list_grow_after446.i
  %bool_true.i = fcmp ueq double %list_value540.i, 0.000000e+00
  br i1 %bool_true.i, label %print_false.i, label %print_true.i

print_string.i:                                   ; preds = %list_grow_after446.i
  %string_id.i = fptoui double %list_value540.i to i32
  %string_ptrs_base.i = load ptr, ptr @pyib_string_ptrs, align 8
  %14 = sext i32 %string_id.i to i64
  %string_ptr_slot.i = getelementptr inbounds ptr, ptr %string_ptrs_base.i, i64 %14
  %string_ptr.i = load ptr, ptr %string_ptr_slot.i, align 8
  %puts1452.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr.i)
  br label %print_after.i

print_list.i:                                     ; preds = %list_grow_after446.i
  %putchar1456.i = tail call i32 @putchar(i32 91)
  %list_len_id.i = fptoui double %list_value540.i to i32
  %list_length_ptr_base552.i = load ptr, ptr @pyib_list_lengths, align 8
  %15 = sext i32 %list_len_id.i to i64
  %list_length_ptr553.i = getelementptr inbounds i32, ptr %list_length_ptr_base552.i, i64 %15
  %list_len554.i = load i32, ptr %list_length_ptr553.i, align 4
  %print_list_keep_going1493.not.i = icmp eq i32 %list_len554.i, 0
  br i1 %print_list_keep_going1493.not.i, label %print_list_after.i, label %print_list_value.peel.i

print_list_value.peel.i:                          ; preds = %print_list.i
  %list_value_base_slot_base557.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot558.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base557.peel.i, i64 %15
  %list_value_base559.peel.i = load ptr, ptr %list_value_base_slot558.peel.i, align 8
  %list_value565.peel.i = load double, ptr %list_value_base559.peel.i, align 8
  %print_inline_number_call.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value565.peel.i)
  %print_list_keep_going.peel.not.i = icmp eq i32 %list_len554.i, 1
  br i1 %print_list_keep_going.peel.not.i, label %print_list_after.i, label %print_list_body.i

print_tuple.i:                                    ; preds = %list_grow_after446.i
  %putchar1453.i = tail call i32 @putchar(i32 40)
  %list_len_id568.i = fptoui double %list_value540.i to i32
  %list_length_ptr_base569.i = load ptr, ptr @pyib_list_lengths, align 8
  %16 = sext i32 %list_len_id568.i to i64
  %list_length_ptr570.i = getelementptr inbounds i32, ptr %list_length_ptr_base569.i, i64 %16
  %list_len571.i = load i32, ptr %list_length_ptr570.i, align 4
  %cond.i = icmp eq i32 %list_len571.i, 0
  br i1 %cond.i, label %print_tuple_close.i, label %print_list_value581.peel.i

print_list_value581.peel.i:                       ; preds = %print_tuple.i
  %list_value_base_slot_base584.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot585.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base584.peel.i, i64 %16
  %list_value_base586.peel.i = load ptr, ptr %list_value_base_slot585.peel.i, align 8
  %list_value592.peel.i = load double, ptr %list_value_base586.peel.i, align 8
  %print_inline_number_call594.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value592.peel.i)
  %cond1516.i = icmp eq i32 %list_len571.i, 1
  br i1 %cond1516.i, label %print_tuple_single_comma.i, label %print_list_body574.i

print_dict.i:                                     ; preds = %list_grow_after446.i
  %putchar.i = tail call i32 @putchar(i32 123)
  unreachable

print_none.i:                                     ; preds = %list_grow_after446.i
  %puts.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.56)
  br label %print_after.i

print_number.i:                                   ; preds = %list_grow_after446.i
  %print_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.46, double %list_value540.i)
  br label %print_after.i

print_after.i:                                    ; preds = %print_tuple_close.i, %print_list_after.i, %print_false.i, %print_true.i, %print_number.i, %print_none.i, %print_string.i
  %list_value_base_slot_base636.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot637.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base636.i, i64 %9
  %list_value_base638.i = load ptr, ptr %list_value_base_slot637.i, align 8
  %list_value_ptr639.i = getelementptr inbounds double, ptr %list_value_base638.i, i64 2
  %list_tag_base_slot_base640.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_value644.i = load double, ptr %list_value_ptr639.i, align 8
  %list_load_id673.i = fptoui double %list_value644.i to i32
  %17 = sext i32 %list_load_id673.i to i64
  %list_value_base_slot675.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base636.i, i64 %17
  %list_value_base676.i = load ptr, ptr %list_value_base_slot675.i, align 8
  %list_tag_base_slot679.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base640.i, i64 %17
  %list_tag_base680.i = load ptr, ptr %list_tag_base_slot679.i, align 8
  %list_value682.i = load double, ptr %list_value_base676.i, align 8
  %list_tag683.i = load i32, ptr %list_tag_base680.i, align 4
  switch i32 %list_tag683.i, label %print_number702.i [
    i32 1, label %print_bool696.i
    i32 5, label %print_list698.i
    i32 7, label %print_tuple699.i
    i32 6, label %print_dict700.i
    i32 4, label %print_string697.i
    i32 10, label %print_none701.i
  ]

print_true.i:                                     ; preds = %print_bool.i
  %puts1460.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.60)
  br label %print_after.i

print_false.i:                                    ; preds = %print_bool.i
  %puts1459.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.59)
  br label %print_after.i

print_list_body.i:                                ; preds = %print_list_value.peel.i, %print_list_body.i
  %storemerge14571494.i = phi i32 [ %print_list_next.i, %print_list_body.i ], [ 1, %print_list_value.peel.i ]
  %print_list_comma_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.35)
  %list_value_base_slot_base557.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot558.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base557.i, i64 %15
  %list_value_base559.i = load ptr, ptr %list_value_base_slot558.i, align 8
  %18 = sext i32 %storemerge14571494.i to i64
  %list_value_ptr560.i = getelementptr inbounds double, ptr %list_value_base559.i, i64 %18
  %list_value565.i = load double, ptr %list_value_ptr560.i, align 8
  %print_inline_number_call.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value565.i)
  %print_list_next.i = add nuw i32 %storemerge14571494.i, 1
  %print_list_keep_going.i = icmp ult i32 %print_list_next.i, %list_len554.i
  br i1 %print_list_keep_going.i, label %print_list_body.i, label %print_list_after.i, !llvm.loop !0

print_list_after.i:                               ; preds = %print_list_body.i, %print_list_value.peel.i, %print_list.i
  %puts1458.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.58)
  br label %print_after.i

print_list_body574.i:                             ; preds = %print_list_value581.peel.i, %print_list_body574.i
  %storemerge1492.i = phi i32 [ %print_list_next596.i, %print_list_body574.i ], [ 1, %print_list_value581.peel.i ]
  %print_list_comma_call582.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.35)
  %list_value_base_slot_base584.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot585.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base584.i, i64 %16
  %list_value_base586.i = load ptr, ptr %list_value_base_slot585.i, align 8
  %19 = sext i32 %storemerge1492.i to i64
  %list_value_ptr587.i = getelementptr inbounds double, ptr %list_value_base586.i, i64 %19
  %list_value592.i = load double, ptr %list_value_ptr587.i, align 8
  %print_inline_number_call594.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value592.i)
  %print_list_next596.i = add nuw i32 %storemerge1492.i, 1
  %print_list_keep_going577.i = icmp ult i32 %print_list_next596.i, %list_len571.i
  br i1 %print_list_keep_going577.i, label %print_list_body574.i, label %print_tuple_close.i, !llvm.loop !2

print_tuple_single_comma.i:                       ; preds = %print_list_value581.peel.i
  %putchar1454.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close.i

print_tuple_close.i:                              ; preds = %print_list_body574.i, %print_tuple_single_comma.i, %print_tuple.i
  %puts1455.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.57)
  br label %print_after.i

print_bool696.i:                                  ; preds = %print_after.i
  %bool_true715.i = fcmp ueq double %list_value682.i, 0.000000e+00
  br i1 %bool_true715.i, label %print_false717.i, label %print_true716.i

print_string697.i:                                ; preds = %print_after.i
  %string_id720.i = fptoui double %list_value682.i to i32
  %string_ptrs_base721.i = load ptr, ptr @pyib_string_ptrs, align 8
  %20 = sext i32 %string_id720.i to i64
  %string_ptr_slot722.i = getelementptr inbounds ptr, ptr %string_ptrs_base721.i, i64 %20
  %string_ptr723.i = load ptr, ptr %string_ptr_slot722.i, align 8
  %puts1462.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr723.i)
  br label %print_after703.i

print_list698.i:                                  ; preds = %print_after.i
  %putchar1468.i = tail call i32 @putchar(i32 91)
  %list_len_id726.i = fptoui double %list_value682.i to i32
  %list_length_ptr_base727.i = load ptr, ptr @pyib_list_lengths, align 8
  %21 = sext i32 %list_len_id726.i to i64
  %list_length_ptr728.i = getelementptr inbounds i32, ptr %list_length_ptr_base727.i, i64 %21
  %list_len729.i = load i32, ptr %list_length_ptr728.i, align 4
  %print_list_keep_going7351497.not.i = icmp eq i32 %list_len729.i, 0
  br i1 %print_list_keep_going7351497.not.i, label %print_list_after733.i, label %print_list_value739.peel.i

print_list_value739.peel.i:                       ; preds = %print_list698.i
  %list_value_base_slot_base742.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot743.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base742.peel.i, i64 %21
  %list_value_base744.peel.i = load ptr, ptr %list_value_base_slot743.peel.i, align 8
  %list_value750.peel.i = load double, ptr %list_value_base744.peel.i, align 8
  %print_inline_number_call752.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value750.peel.i)
  %print_list_keep_going735.peel.not.i = icmp eq i32 %list_len729.i, 1
  br i1 %print_list_keep_going735.peel.not.i, label %print_list_after733.i, label %print_list_body732.i

print_tuple699.i:                                 ; preds = %print_after.i
  %putchar1464.i = tail call i32 @putchar(i32 40)
  %list_len_id757.i = fptoui double %list_value682.i to i32
  %list_length_ptr_base758.i = load ptr, ptr @pyib_list_lengths, align 8
  %22 = sext i32 %list_len_id757.i to i64
  %list_length_ptr759.i = getelementptr inbounds i32, ptr %list_length_ptr_base758.i, i64 %22
  %list_len760.i = load i32, ptr %list_length_ptr759.i, align 4
  %cond1517.i = icmp eq i32 %list_len760.i, 0
  br i1 %cond1517.i, label %print_tuple_close787.i, label %print_list_value770.peel.i

print_list_value770.peel.i:                       ; preds = %print_tuple699.i
  %list_value_base_slot_base773.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot774.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base773.peel.i, i64 %22
  %list_value_base775.peel.i = load ptr, ptr %list_value_base_slot774.peel.i, align 8
  %list_value781.peel.i = load double, ptr %list_value_base775.peel.i, align 8
  %print_inline_number_call783.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value781.peel.i)
  %cond1518.i = icmp eq i32 %list_len760.i, 1
  br i1 %cond1518.i, label %print_tuple_single_comma786.i, label %print_list_body763.i

print_dict700.i:                                  ; preds = %print_after.i
  %putchar1463.i = tail call i32 @putchar(i32 123)
  unreachable

print_none701.i:                                  ; preds = %print_after.i
  %puts1461.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.56)
  br label %print_after703.i

print_number702.i:                                ; preds = %print_after.i
  %print_number_call835.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.46, double %list_value682.i)
  br label %print_after703.i

print_after703.i:                                 ; preds = %print_tuple_close787.i, %print_list_after733.i, %print_false717.i, %print_true716.i, %print_number702.i, %print_none701.i, %print_string697.i
  %list_id846.i = load i32, ptr @pyib_next_list_id, align 4
  %next_list_id847.i = add i32 %list_id846.i, 1
  store i32 %next_list_id847.i, ptr @pyib_next_list_id, align 4
  %list_table_capacity848.i = load i32, ptr @pyib_list_table_capacity, align 4
  %list_table_needs_growth849.not.i = icmp ult i32 %list_id846.i, %list_table_capacity848.i
  br i1 %list_table_needs_growth849.not.i, label %list_table_grow_after851.i, label %list_table_grow850.i

print_true716.i:                                  ; preds = %print_bool696.i
  %puts1472.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.60)
  br label %print_after703.i

print_false717.i:                                 ; preds = %print_bool696.i
  %puts1471.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.59)
  br label %print_after703.i

print_list_body732.i:                             ; preds = %print_list_value739.peel.i, %print_list_body732.i
  %storemerge14691498.i = phi i32 [ %print_list_next754.i, %print_list_body732.i ], [ 1, %print_list_value739.peel.i ]
  %print_list_comma_call740.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.35)
  %list_value_base_slot_base742.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot743.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base742.i, i64 %21
  %list_value_base744.i = load ptr, ptr %list_value_base_slot743.i, align 8
  %23 = sext i32 %storemerge14691498.i to i64
  %list_value_ptr745.i = getelementptr inbounds double, ptr %list_value_base744.i, i64 %23
  %list_value750.i = load double, ptr %list_value_ptr745.i, align 8
  %print_inline_number_call752.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value750.i)
  %print_list_next754.i = add nuw i32 %storemerge14691498.i, 1
  %print_list_keep_going735.i = icmp ult i32 %print_list_next754.i, %list_len729.i
  br i1 %print_list_keep_going735.i, label %print_list_body732.i, label %print_list_after733.i, !llvm.loop !3

print_list_after733.i:                            ; preds = %print_list_body732.i, %print_list_value739.peel.i, %print_list698.i
  %puts1470.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.58)
  br label %print_after703.i

print_list_body763.i:                             ; preds = %print_list_value770.peel.i, %print_list_body763.i
  %storemerge14651496.i = phi i32 [ %print_list_next785.i, %print_list_body763.i ], [ 1, %print_list_value770.peel.i ]
  %print_list_comma_call771.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.35)
  %list_value_base_slot_base773.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot774.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base773.i, i64 %22
  %list_value_base775.i = load ptr, ptr %list_value_base_slot774.i, align 8
  %24 = sext i32 %storemerge14651496.i to i64
  %list_value_ptr776.i = getelementptr inbounds double, ptr %list_value_base775.i, i64 %24
  %list_value781.i = load double, ptr %list_value_ptr776.i, align 8
  %print_inline_number_call783.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value781.i)
  %print_list_next785.i = add nuw i32 %storemerge14651496.i, 1
  %print_list_keep_going766.i = icmp ult i32 %print_list_next785.i, %list_len760.i
  br i1 %print_list_keep_going766.i, label %print_list_body763.i, label %print_tuple_close787.i, !llvm.loop !4

print_tuple_single_comma786.i:                    ; preds = %print_list_value770.peel.i
  %putchar1466.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close787.i

print_tuple_close787.i:                           ; preds = %print_list_body763.i, %print_tuple_single_comma786.i, %print_tuple699.i
  %puts1467.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.57)
  br label %print_after703.i

list_table_grow850.i:                             ; preds = %print_after703.i
  %list_table_is_empty852.i = icmp eq i32 %list_table_capacity848.i, 0
  %list_table_doubled853.i = shl i32 %list_table_capacity848.i, 1
  %list_table_new_capacity854.i = select i1 %list_table_is_empty852.i, i32 256, i32 %list_table_doubled853.i
  %list_table_ptr_bytes855.i = shl i32 %list_table_new_capacity854.i, 3
  %list_table_i32_bytes856.i = shl i32 %list_table_new_capacity854.i, 2
  %list_table_old857.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_table_new858.i = tail call ptr @realloc(ptr %list_table_old857.i, i32 %list_table_ptr_bytes855.i)
  store ptr %list_table_new858.i, ptr @pyib_list_value_ptrs, align 8
  %list_table_old859.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_table_new860.i = tail call ptr @realloc(ptr %list_table_old859.i, i32 %list_table_ptr_bytes855.i)
  store ptr %list_table_new860.i, ptr @pyib_list_tag_ptrs, align 8
  %list_table_old861.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_table_new862.i = tail call ptr @realloc(ptr %list_table_old861.i, i32 %list_table_i32_bytes856.i)
  store ptr %list_table_new862.i, ptr @pyib_list_lengths, align 8
  %list_table_old863.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_table_new864.i = tail call ptr @realloc(ptr %list_table_old863.i, i32 %list_table_i32_bytes856.i)
  store ptr %list_table_new864.i, ptr @pyib_list_capacities, align 8
  store i32 %list_table_new_capacity854.i, ptr @pyib_list_table_capacity, align 4
  br label %list_table_grow_after851.i

list_table_grow_after851.i:                       ; preds = %list_table_grow850.i, %print_after703.i
  %list_length_ptr_base865.i = load ptr, ptr @pyib_list_lengths, align 8
  %25 = sext i32 %list_id846.i to i64
  %list_length_ptr866.i = getelementptr inbounds i32, ptr %list_length_ptr_base865.i, i64 %25
  store i32 0, ptr %list_length_ptr866.i, align 4
  %list_capacity_ptr_base867.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr868.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base867.i, i64 %25
  store i32 8, ptr %list_capacity_ptr868.i, align 4
  %list_values_alloc869.i = tail call ptr @malloc(i32 64)
  %list_tags_alloc870.i = tail call ptr @malloc(i32 32)
  %list_value_base_slot_base871.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot872.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base871.i, i64 %25
  %list_tag_base_slot_base873.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot874.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base873.i, i64 %25
  store ptr %list_values_alloc869.i, ptr %list_value_base_slot872.i, align 8
  store ptr %list_tags_alloc870.i, ptr %list_tag_base_slot874.i, align 8
  %list_length_ptr_base899.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr900.i = getelementptr inbounds i32, ptr %list_length_ptr_base899.i, i64 %9
  %list_len901.i = load i32, ptr %list_length_ptr900.i, align 4
  %list_iter_len_f64.i = uitofp i32 %list_len901.i to double
  %iter_has_next_pos1500.not.i = icmp eq i32 %list_len901.i, 0
  br i1 %iter_has_next_pos1500.not.i, label %b202.i, label %for124_yield.i

for124_yield.i:                                   ; preds = %list_table_grow_after851.i, %list_grow_after1083.i
  %iter_next14991501.i = phi double [ %iter_next.i, %list_grow_after1083.i ], [ 0.000000e+00, %list_table_grow_after851.i ]
  %iter_next.i = fadd double %iter_next14991501.i, 1.000000e+00
  %container_iter_index.i = fptoui double %iter_next14991501.i to i32
  %list_value_base_slot_base917.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot918.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base917.i, i64 %9
  %list_value_base919.i = load ptr, ptr %list_value_base_slot918.i, align 8
  %26 = sext i32 %container_iter_index.i to i64
  %list_value_ptr920.i = getelementptr inbounds double, ptr %list_value_base919.i, i64 %26
  %list_value925.i = load double, ptr %list_value_ptr920.i, align 8
  %list_load_id982.i = fptoui double %list_value925.i to i32
  %27 = sext i32 %list_load_id982.i to i64
  %list_value_base_slot984.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base917.i, i64 %27
  %list_value_base985.i = load ptr, ptr %list_value_base_slot984.i, align 8
  %list_value991.i = load double, ptr %list_value_base985.i, align 8
  %list_value_ptr1032.i = getelementptr inbounds double, ptr %list_value_base985.i, i64 1
  %list_value1037.i = load double, ptr %list_value_ptr1032.i, align 8
  %fadd.i = fadd double %list_value991.i, %list_value1037.i
  %list_length_ptr_base1074.i = load ptr, ptr @pyib_list_lengths, align 8
  %list_length_ptr1075.i = getelementptr inbounds i32, ptr %list_length_ptr_base1074.i, i64 %25
  %list_len1076.i = load i32, ptr %list_length_ptr1075.i, align 4
  %list_capacity_ptr_base1078.i = load ptr, ptr @pyib_list_capacities, align 8
  %list_capacity_ptr1079.i = getelementptr inbounds i32, ptr %list_capacity_ptr_base1078.i, i64 %25
  %list_capacity1080.i = load i32, ptr %list_capacity_ptr1079.i, align 4
  %list_needs_growth1081.not.i = icmp ult i32 %list_len1076.i, %list_capacity1080.i
  br i1 %list_needs_growth1081.not.i, label %list_grow_after1083.i, label %list_grow1082.i

list_grow1082.i:                                  ; preds = %for124_yield.i
  %list_tag_base_slot_base987.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_capacity_doubled1084.i = shl i32 %list_capacity1080.i, 1
  %list_required_capacity1085.i = add i32 %list_len1076.i, 1
  %list_new_capacity1087.i = tail call i32 @llvm.umax.i32(i32 %list_capacity_doubled1084.i, i32 %list_required_capacity1085.i)
  %list_value_bytes1088.i = shl i32 %list_new_capacity1087.i, 3
  %list_tag_bytes1089.i = shl i32 %list_new_capacity1087.i, 2
  %list_value_base_slot1091.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base917.i, i64 %25
  %list_tag_base_slot1093.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base987.i, i64 %25
  %old_list_values1094.i = load ptr, ptr %list_value_base_slot1091.i, align 8
  %old_list_tags1095.i = load ptr, ptr %list_tag_base_slot1093.i, align 8
  %new_list_values1096.i = tail call ptr @realloc(ptr %old_list_values1094.i, i32 %list_value_bytes1088.i)
  %new_list_tags1097.i = tail call ptr @realloc(ptr %old_list_tags1095.i, i32 %list_tag_bytes1089.i)
  store ptr %new_list_values1096.i, ptr %list_value_base_slot1091.i, align 8
  store ptr %new_list_tags1097.i, ptr %list_tag_base_slot1093.i, align 8
  store i32 %list_new_capacity1087.i, ptr %list_capacity_ptr1079.i, align 4
  br label %list_grow_after1083.i

list_grow_after1083.i:                            ; preds = %list_grow1082.i, %for124_yield.i
  %list_value_base_slot_base1099.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1100.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1099.i, i64 %25
  %list_value_base1101.i = load ptr, ptr %list_value_base_slot1100.i, align 8
  %28 = sext i32 %list_len1076.i to i64
  %list_value_ptr1102.i = getelementptr inbounds double, ptr %list_value_base1101.i, i64 %28
  %list_tag_base_slot_base1103.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1104.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1103.i, i64 %25
  %list_tag_base1105.i = load ptr, ptr %list_tag_base_slot1104.i, align 8
  %list_tag_ptr1106.i = getelementptr inbounds i32, ptr %list_tag_base1105.i, i64 %28
  store double %fadd.i, ptr %list_value_ptr1102.i, align 8
  store i32 0, ptr %list_tag_ptr1106.i, align 4
  %list_len_inc1107.i = add i32 %list_len1076.i, 1
  store i32 %list_len_inc1107.i, ptr %list_length_ptr1075.i, align 4
  %iter_has_next_pos.i = fcmp olt double %iter_next.i, %list_iter_len_f64.i
  br i1 %iter_has_next_pos.i, label %for124_yield.i, label %b202.i

for206_yield.i:                                   ; preds = %b202.i, %print_after1210.i
  %iter_next115615061508.i = phi double [ %iter_next1156.i, %print_after1210.i ], [ 0.000000e+00, %b202.i ]
  %iter_next1156.i = fadd double %iter_next115615061508.i, 1.000000e+00
  %container_iter_index1167.i = fptoui double %iter_next115615061508.i to i32
  %list_value_base_slot_base1169.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1170.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1169.i, i64 %25
  %list_value_base1171.i = load ptr, ptr %list_value_base_slot1170.i, align 8
  %29 = sext i32 %container_iter_index1167.i to i64
  %list_value_ptr1172.i = getelementptr inbounds double, ptr %list_value_base1171.i, i64 %29
  %list_tag_base_slot_base1173.i = load ptr, ptr @pyib_list_tag_ptrs, align 8
  %list_tag_base_slot1174.i = getelementptr inbounds ptr, ptr %list_tag_base_slot_base1173.i, i64 %25
  %list_tag_base1175.i = load ptr, ptr %list_tag_base_slot1174.i, align 8
  %list_tag_ptr1176.i = getelementptr inbounds i32, ptr %list_tag_base1175.i, i64 %29
  %list_value1177.i = load double, ptr %list_value_ptr1172.i, align 8
  %list_tag1178.i = load i32, ptr %list_tag_ptr1176.i, align 4
  switch i32 %list_tag1178.i, label %print_number1209.i [
    i32 1, label %print_bool1203.i
    i32 5, label %print_list1205.i
    i32 7, label %print_tuple1206.i
    i32 6, label %print_dict1207.i
    i32 4, label %print_string1204.i
    i32 10, label %print_none1208.i
  ]

print_bool1203.i:                                 ; preds = %for206_yield.i
  %bool_true1222.i = fcmp ueq double %list_value1177.i, 0.000000e+00
  br i1 %bool_true1222.i, label %print_false1224.i, label %print_true1223.i

print_string1204.i:                               ; preds = %for206_yield.i
  %string_id1227.i = fptoui double %list_value1177.i to i32
  %string_ptrs_base1228.i = load ptr, ptr @pyib_string_ptrs, align 8
  %30 = sext i32 %string_id1227.i to i64
  %string_ptr_slot1229.i = getelementptr inbounds ptr, ptr %string_ptrs_base1228.i, i64 %30
  %string_ptr1230.i = load ptr, ptr %string_ptr_slot1229.i, align 8
  %puts1476.i = tail call i32 @puts(ptr nonnull dereferenceable(1) %string_ptr1230.i)
  br label %print_after1210.i

print_list1205.i:                                 ; preds = %for206_yield.i
  %putchar1482.i = tail call i32 @putchar(i32 91)
  %list_len_id1233.i = fptoui double %list_value1177.i to i32
  %list_length_ptr_base1234.i = load ptr, ptr @pyib_list_lengths, align 8
  %31 = sext i32 %list_len_id1233.i to i64
  %list_length_ptr1235.i = getelementptr inbounds i32, ptr %list_length_ptr_base1234.i, i64 %31
  %list_len1236.i = load i32, ptr %list_length_ptr1235.i, align 4
  %print_list_keep_going12421504.not.i = icmp eq i32 %list_len1236.i, 0
  br i1 %print_list_keep_going12421504.not.i, label %print_list_after1240.i, label %print_list_value1246.peel.i

print_list_value1246.peel.i:                      ; preds = %print_list1205.i
  %list_value_base_slot_base1249.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1250.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1249.peel.i, i64 %31
  %list_value_base1251.peel.i = load ptr, ptr %list_value_base_slot1250.peel.i, align 8
  %list_value1257.peel.i = load double, ptr %list_value_base1251.peel.i, align 8
  %print_inline_number_call1259.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value1257.peel.i)
  %print_list_keep_going1242.peel.not.i = icmp eq i32 %list_len1236.i, 1
  br i1 %print_list_keep_going1242.peel.not.i, label %print_list_after1240.i, label %print_list_body1239.i

print_tuple1206.i:                                ; preds = %for206_yield.i
  %putchar1478.i = tail call i32 @putchar(i32 40)
  %list_len_id1264.i = fptoui double %list_value1177.i to i32
  %list_length_ptr_base1265.i = load ptr, ptr @pyib_list_lengths, align 8
  %32 = sext i32 %list_len_id1264.i to i64
  %list_length_ptr1266.i = getelementptr inbounds i32, ptr %list_length_ptr_base1265.i, i64 %32
  %list_len1267.i = load i32, ptr %list_length_ptr1266.i, align 4
  %cond1519.i = icmp eq i32 %list_len1267.i, 0
  br i1 %cond1519.i, label %print_tuple_close1294.i, label %print_list_value1277.peel.i

print_list_value1277.peel.i:                      ; preds = %print_tuple1206.i
  %list_value_base_slot_base1280.peel.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1281.peel.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1280.peel.i, i64 %32
  %list_value_base1282.peel.i = load ptr, ptr %list_value_base_slot1281.peel.i, align 8
  %list_value1288.peel.i = load double, ptr %list_value_base1282.peel.i, align 8
  %print_inline_number_call1290.peel.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value1288.peel.i)
  %cond1520.i = icmp eq i32 %list_len1267.i, 1
  br i1 %cond1520.i, label %print_tuple_single_comma1293.i, label %print_list_body1270.i

print_dict1207.i:                                 ; preds = %for206_yield.i
  %putchar1477.i = tail call i32 @putchar(i32 123)
  unreachable

print_none1208.i:                                 ; preds = %for206_yield.i
  %puts1475.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.56)
  br label %print_after1210.i

print_number1209.i:                               ; preds = %for206_yield.i
  %print_number_call1342.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print.46, double %list_value1177.i)
  br label %print_after1210.i

print_after1210.i:                                ; preds = %print_tuple_close1294.i, %print_list_after1240.i, %print_false1224.i, %print_true1223.i, %print_number1209.i, %print_none1208.i, %print_string1204.i
  %iter_has_next_pos1153.i = fcmp olt double %iter_next1156.i, %list_iter_len_f641134.i
  br i1 %iter_has_next_pos1153.i, label %for206_yield.i, label %py_main.exit

print_true1223.i:                                 ; preds = %print_bool1203.i
  %puts1486.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.60)
  br label %print_after1210.i

print_false1224.i:                                ; preds = %print_bool1203.i
  %puts1485.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.59)
  br label %print_after1210.i

print_list_body1239.i:                            ; preds = %print_list_value1246.peel.i, %print_list_body1239.i
  %storemerge14831505.i = phi i32 [ %print_list_next1261.i, %print_list_body1239.i ], [ 1, %print_list_value1246.peel.i ]
  %print_list_comma_call1247.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.35)
  %list_value_base_slot_base1249.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1250.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1249.i, i64 %31
  %list_value_base1251.i = load ptr, ptr %list_value_base_slot1250.i, align 8
  %33 = sext i32 %storemerge14831505.i to i64
  %list_value_ptr1252.i = getelementptr inbounds double, ptr %list_value_base1251.i, i64 %33
  %list_value1257.i = load double, ptr %list_value_ptr1252.i, align 8
  %print_inline_number_call1259.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value1257.i)
  %print_list_next1261.i = add nuw i32 %storemerge14831505.i, 1
  %print_list_keep_going1242.i = icmp ult i32 %print_list_next1261.i, %list_len1236.i
  br i1 %print_list_keep_going1242.i, label %print_list_body1239.i, label %print_list_after1240.i, !llvm.loop !5

print_list_after1240.i:                           ; preds = %print_list_body1239.i, %print_list_value1246.peel.i, %print_list1205.i
  %puts1484.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.58)
  br label %print_after1210.i

print_list_body1270.i:                            ; preds = %print_list_value1277.peel.i, %print_list_body1270.i
  %storemerge14791503.i = phi i32 [ %print_list_next1292.i, %print_list_body1270.i ], [ 1, %print_list_value1277.peel.i ]
  %print_list_comma_call1278.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @list_comma.35)
  %list_value_base_slot_base1280.i = load ptr, ptr @pyib_list_value_ptrs, align 8
  %list_value_base_slot1281.i = getelementptr inbounds ptr, ptr %list_value_base_slot_base1280.i, i64 %32
  %list_value_base1282.i = load ptr, ptr %list_value_base_slot1281.i, align 8
  %34 = sext i32 %storemerge14791503.i to i64
  %list_value_ptr1283.i = getelementptr inbounds double, ptr %list_value_base1282.i, i64 %34
  %list_value1288.i = load double, ptr %list_value_ptr1283.i, align 8
  %print_inline_number_call1290.i = tail call i32 (ptr, ...) @printf(ptr nonnull dereferenceable(1) @fmt_print_inline.36, double %list_value1288.i)
  %print_list_next1292.i = add nuw i32 %storemerge14791503.i, 1
  %print_list_keep_going1273.i = icmp ult i32 %print_list_next1292.i, %list_len1267.i
  br i1 %print_list_keep_going1273.i, label %print_list_body1270.i, label %print_tuple_close1294.i, !llvm.loop !6

print_tuple_single_comma1293.i:                   ; preds = %print_list_value1277.peel.i
  %putchar1480.i = tail call i32 @putchar(i32 44)
  br label %print_tuple_close1294.i

print_tuple_close1294.i:                          ; preds = %print_list_body1270.i, %print_tuple_single_comma1293.i, %print_tuple1206.i
  %puts1481.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.57)
  br label %print_after1210.i

py_main.exit:                                     ; preds = %print_after1210.i, %b202.i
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
