; ModuleID = 'pyib'
source_filename = "pyib"

@true_text = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@list_open = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@dict_open = private unnamed_addr constant [2 x i8] c"{\00", align 1
@dict_comma = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.1 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_colon = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.2 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_close = private unnamed_addr constant [3 x i8] c"}\0A\00", align 1
@fmt_print = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.floor.f64(double) #0

declare i32 @printf(ptr, ...)

declare ptr @malloc(i32)

declare ptr @realloc(ptr, i32)

declare void @free(ptr)

declare void @exit(i32)

define double @py_main() {
entry:
  %stack = alloca [1024 x double], align 8
  %stack_tags = alloca [1024 x i32], align 4
  %sp = alloca i32, align 4
  %list_value_ptrs = alloca [16 x ptr], align 8
  %list_tag_ptrs = alloca [16 x ptr], align 8
  %list_lengths = alloca [16 x i32], align 4
  %list_capacities = alloca [16 x i32], align 4
  %next_list_id = alloca i32, align 4
  %dict_key_values = alloca [16 x ptr], align 8
  %dict_key_tags = alloca [16 x ptr], align 8
  %dict_values = alloca [16 x ptr], align 8
  %dict_value_tags = alloca [16 x ptr], align 8
  %dict_lengths = alloca [16 x i32], align 4
  %dict_capacities = alloca [16 x i32], align 4
  %next_dict_id = alloca i32, align 4
  store i32 0, ptr %sp, align 4
  store i32 0, ptr %next_list_id, align 4
  store i32 0, ptr %next_dict_id, align 4
  %main_ptr = alloca double, align 8
  %main_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %main_ptr, align 8
  store i32 0, ptr %main_tag_ptr, align 4
  br label %b0

b0:                                               ; preds = %entry
  %sp1 = load i32, ptr %sp, align 4
  %push_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp1
  store double 0.000000e+00, ptr %push_slot, align 8
  %push_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp1
  store i32 0, ptr %push_tag_slot, align 4
  %sp_inc = add i32 %sp1, 1
  store i32 %sp_inc, ptr %sp, align 4
  %sp2 = load i32, ptr %sp, align 4
  %sp_dec = sub i32 %sp2, 1
  store i32 %sp_dec, ptr %sp, align 4
  %pop_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec
  %pop_val = load double, ptr %pop_slot, align 8
  %pop_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec
  %pop_tag = load i32, ptr %pop_tag_slot, align 4
  %sp3 = load i32, ptr %sp, align 4
  %push_slot4 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp3
  store double 0.000000e+00, ptr %push_slot4, align 8
  %push_tag_slot5 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp3
  store i32 0, ptr %push_tag_slot5, align 4
  %sp_inc6 = add i32 %sp3, 1
  store i32 %sp_inc6, ptr %sp, align 4
  %sp7 = load i32, ptr %sp, align 4
  %sp_dec8 = sub i32 %sp7, 1
  store i32 %sp_dec8, ptr %sp, align 4
  %pop_slot9 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec8
  %pop_val10 = load double, ptr %pop_slot9, align 8
  %pop_tag_slot11 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec8
  %pop_tag12 = load i32, ptr %pop_tag_slot11, align 4
  store double %pop_val10, ptr %main_ptr, align 8
  store i32 %pop_tag12, ptr %main_tag_ptr, align 4
  %call = call double @py_fn_main()
  %sp13 = load i32, ptr %sp, align 4
  %push_slot14 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp13
  store double %call, ptr %push_slot14, align 8
  %push_tag_slot15 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp13
  store i32 0, ptr %push_tag_slot15, align 4
  %sp_inc16 = add i32 %sp13, 1
  store i32 %sp_inc16, ptr %sp, align 4
  %sp17 = load i32, ptr %sp, align 4
  %sp_dec18 = sub i32 %sp17, 1
  store i32 %sp_dec18, ptr %sp, align 4
  %pop_slot19 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec18
  %pop_val20 = load double, ptr %pop_slot19, align 8
  %pop_tag_slot21 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec18
  %pop_tag22 = load i32, ptr %pop_tag_slot21, align 4
  %return_value = alloca double, align 8
  store double 0.000000e+00, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

list_free_cond:                                   ; preds = %list_free_body, %b0
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index23 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index23
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index23
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  call void @free(ptr %list_value_base)
  call void @free(ptr %list_tag_base)
  %list_free_current = load i32, ptr %list_free_i, align 4
  %list_free_next = add i32 %list_free_current, 1
  store i32 %list_free_next, ptr %list_free_i, align 4
  br label %list_free_cond

list_free_after:                                  ; preds = %list_free_cond
  %dict_free_count = load i32, ptr %next_dict_id, align 4
  %dict_free_i = alloca i32, align 4
  store i32 0, ptr %dict_free_i, align 4
  br label %dict_free_cond

dict_free_cond:                                   ; preds = %dict_free_body, %list_free_after
  %dict_free_index = load i32, ptr %dict_free_i, align 4
  %dict_free_keep_going = icmp ult i32 %dict_free_index, %dict_free_count
  br i1 %dict_free_keep_going, label %dict_free_body, label %dict_free_after

dict_free_body:                                   ; preds = %dict_free_cond
  %dict_free_index24 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index24
  %dict_key_values_base = load ptr, ptr %dict_key_values_slot, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index24
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index24
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index24
  %dict_value_tags_base = load ptr, ptr %dict_value_tags_slot, align 8
  call void @free(ptr %dict_key_values_base)
  call void @free(ptr %dict_key_tags_base)
  call void @free(ptr %dict_values_base)
  call void @free(ptr %dict_value_tags_base)
  %dict_free_current = load i32, ptr %dict_free_i, align 4
  %dict_free_next = add i32 %dict_free_current, 1
  store i32 %dict_free_next, ptr %dict_free_i, align 4
  br label %dict_free_cond

dict_free_after:                                  ; preds = %dict_free_cond
  %return_value_load = load double, ptr %return_value, align 8
  ret double %return_value_load
}

define double @py_fn_main() {
entry:
  %stack = alloca [1024 x double], align 8
  %stack_tags = alloca [1024 x i32], align 4
  %sp = alloca i32, align 4
  %list_value_ptrs = alloca [16 x ptr], align 8
  %list_tag_ptrs = alloca [16 x ptr], align 8
  %list_lengths = alloca [16 x i32], align 4
  %list_capacities = alloca [16 x i32], align 4
  %next_list_id = alloca i32, align 4
  %dict_key_values = alloca [16 x ptr], align 8
  %dict_key_tags = alloca [16 x ptr], align 8
  %dict_values = alloca [16 x ptr], align 8
  %dict_value_tags = alloca [16 x ptr], align 8
  %dict_lengths = alloca [16 x i32], align 4
  %dict_capacities = alloca [16 x i32], align 4
  %next_dict_id = alloca i32, align 4
  store i32 0, ptr %sp, align 4
  store i32 0, ptr %next_list_id, align 4
  store i32 0, ptr %next_dict_id, align 4
  %i_ptr = alloca double, align 8
  %i_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %i_ptr, align 8
  store i32 0, ptr %i_tag_ptr, align 4
  %j_ptr = alloca double, align 8
  %j_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %j_ptr, align 8
  store i32 0, ptr %j_tag_ptr, align 4
  %total_ptr = alloca double, align 8
  %total_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %total_ptr, align 8
  store i32 0, ptr %total_tag_ptr, align 4
  br label %b0

b0:                                               ; preds = %entry
  %sp1 = load i32, ptr %sp, align 4
  %push_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp1
  store double 0.000000e+00, ptr %push_slot, align 8
  %push_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp1
  store i32 0, ptr %push_tag_slot, align 4
  %sp_inc = add i32 %sp1, 1
  store i32 %sp_inc, ptr %sp, align 4
  %sp2 = load i32, ptr %sp, align 4
  %sp_dec = sub i32 %sp2, 1
  store i32 %sp_dec, ptr %sp, align 4
  %pop_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec
  %pop_val = load double, ptr %pop_slot, align 8
  %pop_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec
  %pop_tag = load i32, ptr %pop_tag_slot, align 4
  store double %pop_val, ptr %total_ptr, align 8
  store i32 %pop_tag, ptr %total_tag_ptr, align 4
  %sp3 = load i32, ptr %sp, align 4
  %push_slot4 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp3
  store double 1.000000e+01, ptr %push_slot4, align 8
  %push_tag_slot5 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp3
  store i32 0, ptr %push_tag_slot5, align 4
  %sp_inc6 = add i32 %sp3, 1
  store i32 %sp_inc6, ptr %sp, align 4
  %sp7 = load i32, ptr %sp, align 4
  %sp_dec8 = sub i32 %sp7, 1
  store i32 %sp_dec8, ptr %sp, align 4
  %pop_slot9 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec8
  %pop_val10 = load double, ptr %pop_slot9, align 8
  %pop_tag_slot11 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec8
  %pop_tag12 = load i32, ptr %pop_tag_slot11, align 4
  %sp13 = load i32, ptr %sp, align 4
  %push_slot14 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp13
  store double %pop_val10, ptr %push_slot14, align 8
  %push_tag_slot15 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp13
  store i32 2, ptr %push_tag_slot15, align 4
  %sp_inc16 = add i32 %sp13, 1
  store i32 %sp_inc16, ptr %sp, align 4
  %sp17 = load i32, ptr %sp, align 4
  %sp_dec18 = sub i32 %sp17, 1
  store i32 %sp_dec18, ptr %sp, align 4
  %pop_slot19 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec18
  %pop_val20 = load double, ptr %pop_slot19, align 8
  %pop_tag_slot21 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec18
  %pop_tag22 = load i32, ptr %pop_tag_slot21, align 4
  %iter28_current = alloca double, align 8
  %iter28_end = alloca double, align 8
  store double 0.000000e+00, ptr %iter28_current, align 8
  %list_len_id = fptoui double %pop_val20 to i32
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len = load i32, ptr %list_length_ptr, align 4
  %list_iter_len_f64 = uitofp i32 %list_len to double
  %iterable_is_list = icmp eq i32 %pop_tag22, 5
  %iter_end_value = select i1 %iterable_is_list, double %list_iter_len_f64, double %pop_val20
  store double %iter_end_value, ptr %iter28_end, align 8
  %sp23 = load i32, ptr %sp, align 4
  %push_slot24 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp23
  store double %pop_val20, ptr %push_slot24, align 8
  %push_tag_slot25 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp23
  store i32 %pop_tag22, ptr %push_tag_slot25, align 4
  %sp_inc26 = add i32 %sp23, 1
  store i32 %sp_inc26, ptr %sp, align 4
  br label %b28

b28:                                              ; preds = %b60, %b44, %b0
  %sp27 = load i32, ptr %sp, align 4
  %sp_dec28 = sub i32 %sp27, 1
  store i32 %sp_dec28, ptr %sp, align 4
  %pop_slot29 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec28
  %pop_val30 = load double, ptr %pop_slot29, align 8
  %pop_tag_slot31 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec28
  %pop_tag32 = load i32, ptr %pop_tag_slot31, align 4
  %iter_current = load double, ptr %iter28_current, align 8
  %iter_end = load double, ptr %iter28_end, align 8
  %iter_has_next = fcmp olt double %iter_current, %iter_end
  br i1 %iter_has_next, label %for28_yield, label %b72

b32:                                              ; preds = %iter_yield_after
  %sp41 = load i32, ptr %sp, align 4
  %sp_dec42 = sub i32 %sp41, 1
  store i32 %sp_dec42, ptr %sp, align 4
  %pop_slot43 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec42
  %pop_val44 = load double, ptr %pop_slot43, align 8
  %pop_tag_slot45 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec42
  %pop_tag46 = load i32, ptr %pop_tag_slot45, align 4
  store double %pop_val44, ptr %i_ptr, align 8
  store i32 %pop_tag46, ptr %i_tag_ptr, align 4
  %load_var = load double, ptr %i_ptr, align 8
  %load_tag = load i32, ptr %i_tag_ptr, align 4
  %sp47 = load i32, ptr %sp, align 4
  %push_slot48 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp47
  store double %load_var, ptr %push_slot48, align 8
  %push_tag_slot49 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp47
  store i32 %load_tag, ptr %push_tag_slot49, align 4
  %sp_inc50 = add i32 %sp47, 1
  store i32 %sp_inc50, ptr %sp, align 4
  %sp51 = load i32, ptr %sp, align 4
  %push_slot52 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp51
  store double 2.000000e+00, ptr %push_slot52, align 8
  %push_tag_slot53 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp51
  store i32 0, ptr %push_tag_slot53, align 4
  %sp_inc54 = add i32 %sp51, 1
  store i32 %sp_inc54, ptr %sp, align 4
  %sp55 = load i32, ptr %sp, align 4
  %sp_dec56 = sub i32 %sp55, 1
  store i32 %sp_dec56, ptr %sp, align 4
  %pop_slot57 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec56
  %pop_val58 = load double, ptr %pop_slot57, align 8
  %pop_tag_slot59 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec56
  %pop_tag60 = load i32, ptr %pop_tag_slot59, align 4
  %sp61 = load i32, ptr %sp, align 4
  %sp_dec62 = sub i32 %sp61, 1
  store i32 %sp_dec62, ptr %sp, align 4
  %pop_slot63 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec62
  %pop_val64 = load double, ptr %pop_slot63, align 8
  %pop_tag_slot65 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec62
  %pop_tag66 = load i32, ptr %pop_tag_slot65, align 4
  %cmp = fcmp oeq double %pop_val64, %pop_val58
  %cmp_f64 = uitofp i1 %cmp to double
  %sp67 = load i32, ptr %sp, align 4
  %push_slot68 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp67
  store double %cmp_f64, ptr %push_slot68, align 8
  %push_tag_slot69 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp67
  store i32 1, ptr %push_tag_slot69, align 4
  %sp_inc70 = add i32 %sp67, 1
  store i32 %sp_inc70, ptr %sp, align 4
  %sp71 = load i32, ptr %sp, align 4
  %sp_dec72 = sub i32 %sp71, 1
  store i32 %sp_dec72, ptr %sp, align 4
  %pop_slot73 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec72
  %pop_val74 = load double, ptr %pop_slot73, align 8
  %pop_tag_slot75 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec72
  %pop_tag76 = load i32, ptr %pop_tag_slot75, align 4
  %if_cmp = fcmp one double %pop_val74, 0.000000e+00
  br i1 %if_cmp, label %b44, label %b46

b44:                                              ; preds = %b32
  br label %b28

b46:                                              ; preds = %b32
  %load_var77 = load double, ptr %i_ptr, align 8
  %load_tag78 = load i32, ptr %i_tag_ptr, align 4
  %sp79 = load i32, ptr %sp, align 4
  %push_slot80 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp79
  store double %load_var77, ptr %push_slot80, align 8
  %push_tag_slot81 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp79
  store i32 %load_tag78, ptr %push_tag_slot81, align 4
  %sp_inc82 = add i32 %sp79, 1
  store i32 %sp_inc82, ptr %sp, align 4
  %sp83 = load i32, ptr %sp, align 4
  %push_slot84 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp83
  store double 7.000000e+00, ptr %push_slot84, align 8
  %push_tag_slot85 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp83
  store i32 0, ptr %push_tag_slot85, align 4
  %sp_inc86 = add i32 %sp83, 1
  store i32 %sp_inc86, ptr %sp, align 4
  %sp87 = load i32, ptr %sp, align 4
  %sp_dec88 = sub i32 %sp87, 1
  store i32 %sp_dec88, ptr %sp, align 4
  %pop_slot89 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec88
  %pop_val90 = load double, ptr %pop_slot89, align 8
  %pop_tag_slot91 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec88
  %pop_tag92 = load i32, ptr %pop_tag_slot91, align 4
  %sp93 = load i32, ptr %sp, align 4
  %sp_dec94 = sub i32 %sp93, 1
  store i32 %sp_dec94, ptr %sp, align 4
  %pop_slot95 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec94
  %pop_val96 = load double, ptr %pop_slot95, align 8
  %pop_tag_slot97 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec94
  %pop_tag98 = load i32, ptr %pop_tag_slot97, align 4
  %cmp99 = fcmp oeq double %pop_val96, %pop_val90
  %cmp_f64100 = uitofp i1 %cmp99 to double
  %sp101 = load i32, ptr %sp, align 4
  %push_slot102 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp101
  store double %cmp_f64100, ptr %push_slot102, align 8
  %push_tag_slot103 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp101
  store i32 1, ptr %push_tag_slot103, align 4
  %sp_inc104 = add i32 %sp101, 1
  store i32 %sp_inc104, ptr %sp, align 4
  %sp105 = load i32, ptr %sp, align 4
  %sp_dec106 = sub i32 %sp105, 1
  store i32 %sp_dec106, ptr %sp, align 4
  %pop_slot107 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec106
  %pop_val108 = load double, ptr %pop_slot107, align 8
  %pop_tag_slot109 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec106
  %pop_tag110 = load i32, ptr %pop_tag_slot109, align 4
  %if_cmp111 = fcmp one double %pop_val108, 0.000000e+00
  br i1 %if_cmp111, label %b56, label %b60

b56:                                              ; preds = %b46
  %sp112 = load i32, ptr %sp, align 4
  %sp_dec113 = sub i32 %sp112, 1
  store i32 %sp_dec113, ptr %sp, align 4
  %pop_slot114 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec113
  %pop_val115 = load double, ptr %pop_slot114, align 8
  %pop_tag_slot116 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec113
  %pop_tag117 = load i32, ptr %pop_tag_slot116, align 4
  br label %b74

b60:                                              ; preds = %b46
  %load_var118 = load double, ptr %total_ptr, align 8
  %load_tag119 = load i32, ptr %total_tag_ptr, align 4
  %sp120 = load i32, ptr %sp, align 4
  %push_slot121 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp120
  store double %load_var118, ptr %push_slot121, align 8
  %push_tag_slot122 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp120
  store i32 %load_tag119, ptr %push_tag_slot122, align 4
  %sp_inc123 = add i32 %sp120, 1
  store i32 %sp_inc123, ptr %sp, align 4
  %load_var124 = load double, ptr %i_ptr, align 8
  %load_tag125 = load i32, ptr %i_tag_ptr, align 4
  %sp126 = load i32, ptr %sp, align 4
  %push_slot127 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp126
  store double %load_var124, ptr %push_slot127, align 8
  %push_tag_slot128 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp126
  store i32 %load_tag125, ptr %push_tag_slot128, align 4
  %sp_inc129 = add i32 %sp126, 1
  store i32 %sp_inc129, ptr %sp, align 4
  %sp130 = load i32, ptr %sp, align 4
  %sp_dec131 = sub i32 %sp130, 1
  store i32 %sp_dec131, ptr %sp, align 4
  %pop_slot132 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec131
  %pop_val133 = load double, ptr %pop_slot132, align 8
  %pop_tag_slot134 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec131
  %pop_tag135 = load i32, ptr %pop_tag_slot134, align 4
  %sp136 = load i32, ptr %sp, align 4
  %sp_dec137 = sub i32 %sp136, 1
  store i32 %sp_dec137, ptr %sp, align 4
  %pop_slot138 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec137
  %pop_val139 = load double, ptr %pop_slot138, align 8
  %pop_tag_slot140 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec137
  %pop_tag141 = load i32, ptr %pop_tag_slot140, align 4
  %fadd = fadd double %pop_val139, %pop_val133
  %sp142 = load i32, ptr %sp, align 4
  %push_slot143 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp142
  store double %fadd, ptr %push_slot143, align 8
  %push_tag_slot144 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp142
  store i32 0, ptr %push_tag_slot144, align 4
  %sp_inc145 = add i32 %sp142, 1
  store i32 %sp_inc145, ptr %sp, align 4
  %sp146 = load i32, ptr %sp, align 4
  %sp_dec147 = sub i32 %sp146, 1
  store i32 %sp_dec147, ptr %sp, align 4
  %pop_slot148 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec147
  %pop_val149 = load double, ptr %pop_slot148, align 8
  %pop_tag_slot150 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec147
  %pop_tag151 = load i32, ptr %pop_tag_slot150, align 4
  store double %pop_val149, ptr %total_ptr, align 8
  store i32 %pop_tag151, ptr %total_tag_ptr, align 4
  br label %b28

b72:                                              ; preds = %b28
  br label %b74

b74:                                              ; preds = %b72, %b56
  %sp152 = load i32, ptr %sp, align 4
  %push_slot153 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp152
  store double 0.000000e+00, ptr %push_slot153, align 8
  %push_tag_slot154 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp152
  store i32 0, ptr %push_tag_slot154, align 4
  %sp_inc155 = add i32 %sp152, 1
  store i32 %sp_inc155, ptr %sp, align 4
  %sp156 = load i32, ptr %sp, align 4
  %sp_dec157 = sub i32 %sp156, 1
  store i32 %sp_dec157, ptr %sp, align 4
  %pop_slot158 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec157
  %pop_val159 = load double, ptr %pop_slot158, align 8
  %pop_tag_slot160 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec157
  %pop_tag161 = load i32, ptr %pop_tag_slot160, align 4
  store double %pop_val159, ptr %j_ptr, align 8
  store i32 %pop_tag161, ptr %j_tag_ptr, align 4
  br label %b78

b78:                                              ; preds = %b108, %b74
  %load_var162 = load double, ptr %j_ptr, align 8
  %load_tag163 = load i32, ptr %j_tag_ptr, align 4
  %sp164 = load i32, ptr %sp, align 4
  %push_slot165 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp164
  store double %load_var162, ptr %push_slot165, align 8
  %push_tag_slot166 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp164
  store i32 %load_tag163, ptr %push_tag_slot166, align 4
  %sp_inc167 = add i32 %sp164, 1
  store i32 %sp_inc167, ptr %sp, align 4
  %sp168 = load i32, ptr %sp, align 4
  %push_slot169 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp168
  store double 7.000000e+00, ptr %push_slot169, align 8
  %push_tag_slot170 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp168
  store i32 0, ptr %push_tag_slot170, align 4
  %sp_inc171 = add i32 %sp168, 1
  store i32 %sp_inc171, ptr %sp, align 4
  %sp172 = load i32, ptr %sp, align 4
  %sp_dec173 = sub i32 %sp172, 1
  store i32 %sp_dec173, ptr %sp, align 4
  %pop_slot174 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec173
  %pop_val175 = load double, ptr %pop_slot174, align 8
  %pop_tag_slot176 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec173
  %pop_tag177 = load i32, ptr %pop_tag_slot176, align 4
  %sp178 = load i32, ptr %sp, align 4
  %sp_dec179 = sub i32 %sp178, 1
  store i32 %sp_dec179, ptr %sp, align 4
  %pop_slot180 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec179
  %pop_val181 = load double, ptr %pop_slot180, align 8
  %pop_tag_slot182 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec179
  %pop_tag183 = load i32, ptr %pop_tag_slot182, align 4
  %cmp184 = fcmp olt double %pop_val181, %pop_val175
  %cmp_f64185 = uitofp i1 %cmp184 to double
  %sp186 = load i32, ptr %sp, align 4
  %push_slot187 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp186
  store double %cmp_f64185, ptr %push_slot187, align 8
  %push_tag_slot188 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp186
  store i32 1, ptr %push_tag_slot188, align 4
  %sp_inc189 = add i32 %sp186, 1
  store i32 %sp_inc189, ptr %sp, align 4
  %sp190 = load i32, ptr %sp, align 4
  %sp_dec191 = sub i32 %sp190, 1
  store i32 %sp_dec191, ptr %sp, align 4
  %pop_slot192 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec191
  %pop_val193 = load double, ptr %pop_slot192, align 8
  %pop_tag_slot194 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec191
  %pop_tag195 = load i32, ptr %pop_tag_slot194, align 4
  %if_cmp196 = fcmp one double %pop_val193, 0.000000e+00
  br i1 %if_cmp196, label %b88, label %b144

b88:                                              ; preds = %b142, %b78
  %load_var197 = load double, ptr %j_ptr, align 8
  %load_tag198 = load i32, ptr %j_tag_ptr, align 4
  %sp199 = load i32, ptr %sp, align 4
  %push_slot200 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp199
  store double %load_var197, ptr %push_slot200, align 8
  %push_tag_slot201 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp199
  store i32 %load_tag198, ptr %push_tag_slot201, align 4
  %sp_inc202 = add i32 %sp199, 1
  store i32 %sp_inc202, ptr %sp, align 4
  %sp203 = load i32, ptr %sp, align 4
  %push_slot204 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp203
  store double 1.000000e+00, ptr %push_slot204, align 8
  %push_tag_slot205 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp203
  store i32 0, ptr %push_tag_slot205, align 4
  %sp_inc206 = add i32 %sp203, 1
  store i32 %sp_inc206, ptr %sp, align 4
  %sp207 = load i32, ptr %sp, align 4
  %sp_dec208 = sub i32 %sp207, 1
  store i32 %sp_dec208, ptr %sp, align 4
  %pop_slot209 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec208
  %pop_val210 = load double, ptr %pop_slot209, align 8
  %pop_tag_slot211 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec208
  %pop_tag212 = load i32, ptr %pop_tag_slot211, align 4
  %sp213 = load i32, ptr %sp, align 4
  %sp_dec214 = sub i32 %sp213, 1
  store i32 %sp_dec214, ptr %sp, align 4
  %pop_slot215 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec214
  %pop_val216 = load double, ptr %pop_slot215, align 8
  %pop_tag_slot217 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec214
  %pop_tag218 = load i32, ptr %pop_tag_slot217, align 4
  %fadd219 = fadd double %pop_val216, %pop_val210
  %sp220 = load i32, ptr %sp, align 4
  %push_slot221 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp220
  store double %fadd219, ptr %push_slot221, align 8
  %push_tag_slot222 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp220
  store i32 0, ptr %push_tag_slot222, align 4
  %sp_inc223 = add i32 %sp220, 1
  store i32 %sp_inc223, ptr %sp, align 4
  %sp224 = load i32, ptr %sp, align 4
  %sp_dec225 = sub i32 %sp224, 1
  store i32 %sp_dec225, ptr %sp, align 4
  %pop_slot226 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec225
  %pop_val227 = load double, ptr %pop_slot226, align 8
  %pop_tag_slot228 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec225
  %pop_tag229 = load i32, ptr %pop_tag_slot228, align 4
  store double %pop_val227, ptr %j_ptr, align 8
  store i32 %pop_tag229, ptr %j_tag_ptr, align 4
  %load_var230 = load double, ptr %j_ptr, align 8
  %load_tag231 = load i32, ptr %j_tag_ptr, align 4
  %sp232 = load i32, ptr %sp, align 4
  %push_slot233 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp232
  store double %load_var230, ptr %push_slot233, align 8
  %push_tag_slot234 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp232
  store i32 %load_tag231, ptr %push_tag_slot234, align 4
  %sp_inc235 = add i32 %sp232, 1
  store i32 %sp_inc235, ptr %sp, align 4
  %sp236 = load i32, ptr %sp, align 4
  %push_slot237 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp236
  store double 3.000000e+00, ptr %push_slot237, align 8
  %push_tag_slot238 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp236
  store i32 0, ptr %push_tag_slot238, align 4
  %sp_inc239 = add i32 %sp236, 1
  store i32 %sp_inc239, ptr %sp, align 4
  %sp240 = load i32, ptr %sp, align 4
  %sp_dec241 = sub i32 %sp240, 1
  store i32 %sp_dec241, ptr %sp, align 4
  %pop_slot242 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec241
  %pop_val243 = load double, ptr %pop_slot242, align 8
  %pop_tag_slot244 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec241
  %pop_tag245 = load i32, ptr %pop_tag_slot244, align 4
  %sp246 = load i32, ptr %sp, align 4
  %sp_dec247 = sub i32 %sp246, 1
  store i32 %sp_dec247, ptr %sp, align 4
  %pop_slot248 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec247
  %pop_val249 = load double, ptr %pop_slot248, align 8
  %pop_tag_slot250 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec247
  %pop_tag251 = load i32, ptr %pop_tag_slot250, align 4
  %cmp252 = fcmp oeq double %pop_val249, %pop_val243
  %cmp_f64253 = uitofp i1 %cmp252 to double
  %sp254 = load i32, ptr %sp, align 4
  %push_slot255 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp254
  store double %cmp_f64253, ptr %push_slot255, align 8
  %push_tag_slot256 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp254
  store i32 1, ptr %push_tag_slot256, align 4
  %sp_inc257 = add i32 %sp254, 1
  store i32 %sp_inc257, ptr %sp, align 4
  %sp258 = load i32, ptr %sp, align 4
  %sp_dec259 = sub i32 %sp258, 1
  store i32 %sp_dec259, ptr %sp, align 4
  %pop_slot260 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec259
  %pop_val261 = load double, ptr %pop_slot260, align 8
  %pop_tag_slot262 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec259
  %pop_tag263 = load i32, ptr %pop_tag_slot262, align 4
  %if_cmp264 = fcmp one double %pop_val261, 0.000000e+00
  br i1 %if_cmp264, label %b108, label %b110

b108:                                             ; preds = %b88
  br label %b78

b110:                                             ; preds = %b88
  %load_var265 = load double, ptr %j_ptr, align 8
  %load_tag266 = load i32, ptr %j_tag_ptr, align 4
  %sp267 = load i32, ptr %sp, align 4
  %push_slot268 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp267
  store double %load_var265, ptr %push_slot268, align 8
  %push_tag_slot269 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp267
  store i32 %load_tag266, ptr %push_tag_slot269, align 4
  %sp_inc270 = add i32 %sp267, 1
  store i32 %sp_inc270, ptr %sp, align 4
  %sp271 = load i32, ptr %sp, align 4
  %push_slot272 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp271
  store double 6.000000e+00, ptr %push_slot272, align 8
  %push_tag_slot273 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp271
  store i32 0, ptr %push_tag_slot273, align 4
  %sp_inc274 = add i32 %sp271, 1
  store i32 %sp_inc274, ptr %sp, align 4
  %sp275 = load i32, ptr %sp, align 4
  %sp_dec276 = sub i32 %sp275, 1
  store i32 %sp_dec276, ptr %sp, align 4
  %pop_slot277 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec276
  %pop_val278 = load double, ptr %pop_slot277, align 8
  %pop_tag_slot279 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec276
  %pop_tag280 = load i32, ptr %pop_tag_slot279, align 4
  %sp281 = load i32, ptr %sp, align 4
  %sp_dec282 = sub i32 %sp281, 1
  store i32 %sp_dec282, ptr %sp, align 4
  %pop_slot283 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec282
  %pop_val284 = load double, ptr %pop_slot283, align 8
  %pop_tag_slot285 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec282
  %pop_tag286 = load i32, ptr %pop_tag_slot285, align 4
  %cmp287 = fcmp oeq double %pop_val284, %pop_val278
  %cmp_f64288 = uitofp i1 %cmp287 to double
  %sp289 = load i32, ptr %sp, align 4
  %push_slot290 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp289
  store double %cmp_f64288, ptr %push_slot290, align 8
  %push_tag_slot291 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp289
  store i32 1, ptr %push_tag_slot291, align 4
  %sp_inc292 = add i32 %sp289, 1
  store i32 %sp_inc292, ptr %sp, align 4
  %sp293 = load i32, ptr %sp, align 4
  %sp_dec294 = sub i32 %sp293, 1
  store i32 %sp_dec294, ptr %sp, align 4
  %pop_slot295 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec294
  %pop_val296 = load double, ptr %pop_slot295, align 8
  %pop_tag_slot297 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec294
  %pop_tag298 = load i32, ptr %pop_tag_slot297, align 4
  %if_cmp299 = fcmp one double %pop_val296, 0.000000e+00
  br i1 %if_cmp299, label %b120, label %b122

b120:                                             ; preds = %b110
  br label %b144

b122:                                             ; preds = %b110
  %load_var300 = load double, ptr %total_ptr, align 8
  %load_tag301 = load i32, ptr %total_tag_ptr, align 4
  %sp302 = load i32, ptr %sp, align 4
  %push_slot303 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp302
  store double %load_var300, ptr %push_slot303, align 8
  %push_tag_slot304 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp302
  store i32 %load_tag301, ptr %push_tag_slot304, align 4
  %sp_inc305 = add i32 %sp302, 1
  store i32 %sp_inc305, ptr %sp, align 4
  %load_var306 = load double, ptr %j_ptr, align 8
  %load_tag307 = load i32, ptr %j_tag_ptr, align 4
  %sp308 = load i32, ptr %sp, align 4
  %push_slot309 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp308
  store double %load_var306, ptr %push_slot309, align 8
  %push_tag_slot310 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp308
  store i32 %load_tag307, ptr %push_tag_slot310, align 4
  %sp_inc311 = add i32 %sp308, 1
  store i32 %sp_inc311, ptr %sp, align 4
  %sp312 = load i32, ptr %sp, align 4
  %sp_dec313 = sub i32 %sp312, 1
  store i32 %sp_dec313, ptr %sp, align 4
  %pop_slot314 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec313
  %pop_val315 = load double, ptr %pop_slot314, align 8
  %pop_tag_slot316 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec313
  %pop_tag317 = load i32, ptr %pop_tag_slot316, align 4
  %sp318 = load i32, ptr %sp, align 4
  %sp_dec319 = sub i32 %sp318, 1
  store i32 %sp_dec319, ptr %sp, align 4
  %pop_slot320 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec319
  %pop_val321 = load double, ptr %pop_slot320, align 8
  %pop_tag_slot322 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec319
  %pop_tag323 = load i32, ptr %pop_tag_slot322, align 4
  %fadd324 = fadd double %pop_val321, %pop_val315
  %sp325 = load i32, ptr %sp, align 4
  %push_slot326 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp325
  store double %fadd324, ptr %push_slot326, align 8
  %push_tag_slot327 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp325
  store i32 0, ptr %push_tag_slot327, align 4
  %sp_inc328 = add i32 %sp325, 1
  store i32 %sp_inc328, ptr %sp, align 4
  %sp329 = load i32, ptr %sp, align 4
  %sp_dec330 = sub i32 %sp329, 1
  store i32 %sp_dec330, ptr %sp, align 4
  %pop_slot331 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec330
  %pop_val332 = load double, ptr %pop_slot331, align 8
  %pop_tag_slot333 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec330
  %pop_tag334 = load i32, ptr %pop_tag_slot333, align 4
  store double %pop_val332, ptr %total_ptr, align 8
  store i32 %pop_tag334, ptr %total_tag_ptr, align 4
  %load_var335 = load double, ptr %j_ptr, align 8
  %load_tag336 = load i32, ptr %j_tag_ptr, align 4
  %sp337 = load i32, ptr %sp, align 4
  %push_slot338 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp337
  store double %load_var335, ptr %push_slot338, align 8
  %push_tag_slot339 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp337
  store i32 %load_tag336, ptr %push_tag_slot339, align 4
  %sp_inc340 = add i32 %sp337, 1
  store i32 %sp_inc340, ptr %sp, align 4
  %sp341 = load i32, ptr %sp, align 4
  %push_slot342 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp341
  store double 7.000000e+00, ptr %push_slot342, align 8
  %push_tag_slot343 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp341
  store i32 0, ptr %push_tag_slot343, align 4
  %sp_inc344 = add i32 %sp341, 1
  store i32 %sp_inc344, ptr %sp, align 4
  %sp345 = load i32, ptr %sp, align 4
  %sp_dec346 = sub i32 %sp345, 1
  store i32 %sp_dec346, ptr %sp, align 4
  %pop_slot347 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec346
  %pop_val348 = load double, ptr %pop_slot347, align 8
  %pop_tag_slot349 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec346
  %pop_tag350 = load i32, ptr %pop_tag_slot349, align 4
  %sp351 = load i32, ptr %sp, align 4
  %sp_dec352 = sub i32 %sp351, 1
  store i32 %sp_dec352, ptr %sp, align 4
  %pop_slot353 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec352
  %pop_val354 = load double, ptr %pop_slot353, align 8
  %pop_tag_slot355 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec352
  %pop_tag356 = load i32, ptr %pop_tag_slot355, align 4
  %cmp357 = fcmp olt double %pop_val354, %pop_val348
  %cmp_f64358 = uitofp i1 %cmp357 to double
  %sp359 = load i32, ptr %sp, align 4
  %push_slot360 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp359
  store double %cmp_f64358, ptr %push_slot360, align 8
  %push_tag_slot361 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp359
  store i32 1, ptr %push_tag_slot361, align 4
  %sp_inc362 = add i32 %sp359, 1
  store i32 %sp_inc362, ptr %sp, align 4
  %sp363 = load i32, ptr %sp, align 4
  %sp_dec364 = sub i32 %sp363, 1
  store i32 %sp_dec364, ptr %sp, align 4
  %pop_slot365 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec364
  %pop_val366 = load double, ptr %pop_slot365, align 8
  %pop_tag_slot367 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec364
  %pop_tag368 = load i32, ptr %pop_tag_slot367, align 4
  %if_cmp369 = fcmp one double %pop_val366, 0.000000e+00
  br i1 %if_cmp369, label %b142, label %b144

b142:                                             ; preds = %b122
  br label %b88

b144:                                             ; preds = %b122, %b120, %b78
  %load_var370 = load double, ptr %total_ptr, align 8
  %load_tag371 = load i32, ptr %total_tag_ptr, align 4
  %sp372 = load i32, ptr %sp, align 4
  %push_slot373 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp372
  store double %load_var370, ptr %push_slot373, align 8
  %push_tag_slot374 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp372
  store i32 %load_tag371, ptr %push_tag_slot374, align 4
  %sp_inc375 = add i32 %sp372, 1
  store i32 %sp_inc375, ptr %sp, align 4
  %sp376 = load i32, ptr %sp, align 4
  %sp_dec377 = sub i32 %sp376, 1
  store i32 %sp_dec377, ptr %sp, align 4
  %pop_slot378 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec377
  %pop_val379 = load double, ptr %pop_slot378, align 8
  %pop_tag_slot380 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec377
  %pop_tag381 = load i32, ptr %pop_tag_slot380, align 4
  %is_bool = icmp eq i32 %pop_tag381, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

for28_yield:                                      ; preds = %b28
  %iter_next = fadd double %iter_current, 1.000000e+00
  store double %iter_next, ptr %iter28_current, align 8
  %sp33 = load i32, ptr %sp, align 4
  %push_slot34 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp33
  store double %pop_val30, ptr %push_slot34, align 8
  %push_tag_slot35 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp33
  store i32 %pop_tag32, ptr %push_tag_slot35, align 4
  %sp_inc36 = add i32 %sp33, 1
  store i32 %sp_inc36, ptr %sp, align 4
  %iter_item_value = alloca double, align 8
  %iter_item_tag = alloca i32, align 4
  %iter_marker_is_list = icmp eq i32 %pop_tag32, 5
  br i1 %iter_marker_is_list, label %iter_yield_list, label %iter_yield_range

iter_yield_list:                                  ; preds = %for28_yield
  %list_iter_index = fptoui double %iter_current to i32
  %list_load_id = fptoui double %pop_val30 to i32
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i32 %list_iter_index
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i32 %list_iter_index
  %list_value = load double, ptr %list_value_ptr, align 8
  %list_tag = load i32, ptr %list_tag_ptr, align 4
  store double %list_value, ptr %iter_item_value, align 8
  store i32 %list_tag, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_range:                                 ; preds = %for28_yield
  store double %iter_current, ptr %iter_item_value, align 8
  store i32 0, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_after:                                 ; preds = %iter_yield_range, %iter_yield_list
  %iter_item_value_load = load double, ptr %iter_item_value, align 8
  %iter_item_tag_load = load i32, ptr %iter_item_tag, align 4
  %sp37 = load i32, ptr %sp, align 4
  %push_slot38 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp37
  store double %iter_item_value_load, ptr %push_slot38, align 8
  %push_tag_slot39 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp37
  store i32 %iter_item_tag_load, ptr %push_tag_slot39, align 4
  %sp_inc40 = add i32 %sp37, 1
  store i32 %sp_inc40, ptr %sp, align 4
  br label %b32

print_bool:                                       ; preds = %b144
  %bool_true = fcmp one double %pop_val379, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_dict
  %string_id = fptoui double %pop_val379 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id382 = fptoui double %pop_val379 to i32
  %list_length_ptr383 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id382
  %list_len384 = load i32, ptr %list_length_ptr383, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict:                                       ; preds = %print_dispatch_non_list
  %print_dict_open = call i32 (ptr, ...) @printf(ptr @dict_open)
  %dict_len_id = fptoui double %pop_val379 to i32
  %dict_length_ptr = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id
  %dict_len = load i32, ptr %dict_length_ptr, align 4
  %print_dict_id = fptoui double %pop_val379 to i32
  %print_dict_i = alloca i32, align 4
  store i32 0, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_number:                                     ; preds = %print_dispatch_non_dict
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val379)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_dict_after, %print_list_after, %print_string_default, %print_false, %print_true
  %sp399 = load i32, ptr %sp, align 4
  %push_slot400 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp399
  store double 0.000000e+00, ptr %push_slot400, align 8
  %push_tag_slot401 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp399
  store i32 0, ptr %push_tag_slot401, align 4
  %sp_inc402 = add i32 %sp399, 1
  store i32 %sp_inc402, ptr %sp, align 4
  %sp403 = load i32, ptr %sp, align 4
  %sp_dec404 = sub i32 %sp403, 1
  store i32 %sp_dec404, ptr %sp, align 4
  %pop_slot405 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec404
  %pop_val406 = load double, ptr %pop_slot405, align 8
  %pop_tag_slot407 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec404
  %pop_tag408 = load i32, ptr %pop_tag_slot407, align 4
  %return_value = alloca double, align 8
  store double 0.000000e+00, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

print_dispatch_non_bool:                          ; preds = %b144
  %is_list = icmp eq i32 %pop_tag381, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_dict = icmp eq i32 %pop_tag381, 6
  br i1 %is_dict, label %print_dict, label %print_dispatch_non_dict

print_dispatch_non_dict:                          ; preds = %print_dispatch_non_list
  %is_string = icmp eq i32 %pop_tag381, 4
  br i1 %is_string, label %print_string, label %print_number

print_true:                                       ; preds = %print_bool
  %print_true_call = call i32 (ptr, ...) @printf(ptr @true_text)
  br label %print_after

print_false:                                      ; preds = %print_bool
  %print_false_call = call i32 (ptr, ...) @printf(ptr @false_text)
  br label %print_after

print_string_default:                             ; preds = %print_string
  br label %print_after

print_list_cond:                                  ; preds = %print_list_value, %print_list
  %print_list_index = load i32, ptr %print_list_i, align 4
  %print_list_keep_going = icmp ult i32 %print_list_index, %list_len384
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after

print_list_body:                                  ; preds = %print_list_cond
  %print_list_index385 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index385, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id386 = fptoui double %pop_val379 to i32
  %list_value_base_slot387 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id386
  %list_value_base388 = load ptr, ptr %list_value_base_slot387, align 8
  %list_value_ptr389 = getelementptr inbounds double, ptr %list_value_base388, i32 %print_list_index385
  %list_tag_base_slot390 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id386
  %list_tag_base391 = load ptr, ptr %list_tag_base_slot390, align 8
  %list_tag_ptr392 = getelementptr inbounds i32, ptr %list_tag_base391, i32 %print_list_index385
  %list_value393 = load double, ptr %list_value_ptr389, align 8
  %list_tag394 = load i32, ptr %list_tag_ptr392, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline, double %list_value393)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict_cond:                                  ; preds = %print_dict_value, %print_dict
  %print_dict_index = load i32, ptr %print_dict_i, align 4
  %print_dict_keep_going = icmp ult i32 %print_dict_index, %dict_len
  br i1 %print_dict_keep_going, label %print_dict_body, label %print_dict_after

print_dict_body:                                  ; preds = %print_dict_cond
  %print_dict_index395 = load i32, ptr %print_dict_i, align 4
  %print_dict_is_first = icmp eq i32 %print_dict_index395, 0
  br i1 %print_dict_is_first, label %print_dict_value, label %print_dict_comma

print_dict_after:                                 ; preds = %print_dict_cond
  %print_dict_close = call i32 (ptr, ...) @printf(ptr @dict_close)
  br label %print_after

print_dict_comma:                                 ; preds = %print_dict_body
  %print_dict_comma_call = call i32 (ptr, ...) @printf(ptr @dict_comma)
  br label %print_dict_value

print_dict_value:                                 ; preds = %print_dict_comma, %print_dict_body
  %dict_key_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %print_dict_id
  %dict_key_values_base = load ptr, ptr %dict_key_values_slot, align 8
  %dict_key_value_ptr = getelementptr inbounds double, ptr %dict_key_values_base, i32 %print_dict_index395
  %print_dict_key = load double, ptr %dict_key_value_ptr, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_key_tag_ptr = getelementptr inbounds i32, ptr %dict_key_tags_base, i32 %print_dict_index395
  %print_dict_key_tag = load i32, ptr %dict_key_tag_ptr, align 4
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_ptr = getelementptr inbounds double, ptr %dict_values_base, i32 %print_dict_index395
  %print_dict_value396 = load double, ptr %dict_value_ptr, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id
  %dict_value_tags_base = load ptr, ptr %dict_value_tags_slot, align 8
  %dict_value_tag_ptr = getelementptr inbounds i32, ptr %dict_value_tags_base, i32 %print_dict_index395
  %print_dict_value_tag = load i32, ptr %dict_value_tag_ptr, align 4
  %print_inline_number_call397 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.1, double %print_dict_key)
  %print_dict_colon = call i32 (ptr, ...) @printf(ptr @dict_colon)
  %print_inline_number_call398 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.2, double %print_dict_value396)
  %print_dict_current = load i32, ptr %print_dict_i, align 4
  %print_dict_next = add i32 %print_dict_current, 1
  store i32 %print_dict_next, ptr %print_dict_i, align 4
  br label %print_dict_cond

list_free_cond:                                   ; preds = %list_free_body, %print_after
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index409 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot410 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index409
  %list_value_base411 = load ptr, ptr %list_value_base_slot410, align 8
  %list_tag_base_slot412 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index409
  %list_tag_base413 = load ptr, ptr %list_tag_base_slot412, align 8
  call void @free(ptr %list_value_base411)
  call void @free(ptr %list_tag_base413)
  %list_free_current = load i32, ptr %list_free_i, align 4
  %list_free_next = add i32 %list_free_current, 1
  store i32 %list_free_next, ptr %list_free_i, align 4
  br label %list_free_cond

list_free_after:                                  ; preds = %list_free_cond
  %dict_free_count = load i32, ptr %next_dict_id, align 4
  %dict_free_i = alloca i32, align 4
  store i32 0, ptr %dict_free_i, align 4
  br label %dict_free_cond

dict_free_cond:                                   ; preds = %dict_free_body, %list_free_after
  %dict_free_index = load i32, ptr %dict_free_i, align 4
  %dict_free_keep_going = icmp ult i32 %dict_free_index, %dict_free_count
  br i1 %dict_free_keep_going, label %dict_free_body, label %dict_free_after

dict_free_body:                                   ; preds = %dict_free_cond
  %dict_free_index414 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot415 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index414
  %dict_key_values_base416 = load ptr, ptr %dict_key_values_slot415, align 8
  %dict_key_tags_slot417 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index414
  %dict_key_tags_base418 = load ptr, ptr %dict_key_tags_slot417, align 8
  %dict_values_slot419 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index414
  %dict_values_base420 = load ptr, ptr %dict_values_slot419, align 8
  %dict_value_tags_slot421 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index414
  %dict_value_tags_base422 = load ptr, ptr %dict_value_tags_slot421, align 8
  call void @free(ptr %dict_key_values_base416)
  call void @free(ptr %dict_key_tags_base418)
  call void @free(ptr %dict_values_base420)
  call void @free(ptr %dict_value_tags_base422)
  %dict_free_current = load i32, ptr %dict_free_i, align 4
  %dict_free_next = add i32 %dict_free_current, 1
  store i32 %dict_free_next, ptr %dict_free_i, align 4
  br label %dict_free_cond

dict_free_after:                                  ; preds = %dict_free_cond
  %return_value_load = load double, ptr %return_value, align 8
  ret double %return_value_load
}

define i32 @main() {
entry:
  %py_main_ret = call double @py_main()
  ret i32 0
}

attributes #0 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
