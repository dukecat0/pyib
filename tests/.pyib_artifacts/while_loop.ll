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
@true_text.3 = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text.4 = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@list_open.5 = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma.6 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.7 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close.8 = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@dict_open.9 = private unnamed_addr constant [2 x i8] c"{\00", align 1
@dict_comma.10 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.11 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_colon.12 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.13 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_close.14 = private unnamed_addr constant [3 x i8] c"}\0A\00", align 1
@fmt_print.15 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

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
  %countdown_ptr = alloca double, align 8
  %countdown_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %countdown_ptr, align 8
  store i32 0, ptr %countdown_tag_ptr, align 4
  %i_ptr = alloca double, align 8
  %i_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %i_ptr, align 8
  store i32 0, ptr %i_tag_ptr, align 4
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
  store double %pop_val, ptr %i_ptr, align 8
  store i32 %pop_tag, ptr %i_tag_ptr, align 4
  %load_var = load double, ptr %i_ptr, align 8
  %load_tag = load i32, ptr %i_tag_ptr, align 4
  %sp3 = load i32, ptr %sp, align 4
  %push_slot4 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp3
  store double %load_var, ptr %push_slot4, align 8
  %push_tag_slot5 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp3
  store i32 %load_tag, ptr %push_tag_slot5, align 4
  %sp_inc6 = add i32 %sp3, 1
  store i32 %sp_inc6, ptr %sp, align 4
  %sp7 = load i32, ptr %sp, align 4
  %push_slot8 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp7
  store double 5.000000e+00, ptr %push_slot8, align 8
  %push_tag_slot9 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp7
  store i32 0, ptr %push_tag_slot9, align 4
  %sp_inc10 = add i32 %sp7, 1
  store i32 %sp_inc10, ptr %sp, align 4
  %sp11 = load i32, ptr %sp, align 4
  %sp_dec12 = sub i32 %sp11, 1
  store i32 %sp_dec12, ptr %sp, align 4
  %pop_slot13 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec12
  %pop_val14 = load double, ptr %pop_slot13, align 8
  %pop_tag_slot15 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec12
  %pop_tag16 = load i32, ptr %pop_tag_slot15, align 4
  %sp17 = load i32, ptr %sp, align 4
  %sp_dec18 = sub i32 %sp17, 1
  store i32 %sp_dec18, ptr %sp, align 4
  %pop_slot19 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec18
  %pop_val20 = load double, ptr %pop_slot19, align 8
  %pop_tag_slot21 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec18
  %pop_tag22 = load i32, ptr %pop_tag_slot21, align 4
  %cmp = fcmp olt double %pop_val20, %pop_val14
  %cmp_f64 = uitofp i1 %cmp to double
  %sp23 = load i32, ptr %sp, align 4
  %push_slot24 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp23
  store double %cmp_f64, ptr %push_slot24, align 8
  %push_tag_slot25 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp23
  store i32 1, ptr %push_tag_slot25, align 4
  %sp_inc26 = add i32 %sp23, 1
  store i32 %sp_inc26, ptr %sp, align 4
  %sp27 = load i32, ptr %sp, align 4
  %sp_dec28 = sub i32 %sp27, 1
  store i32 %sp_dec28, ptr %sp, align 4
  %pop_slot29 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec28
  %pop_val30 = load double, ptr %pop_slot29, align 8
  %pop_tag_slot31 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec28
  %pop_tag32 = load i32, ptr %pop_tag_slot31, align 4
  %if_cmp = fcmp one double %pop_val30, 0.000000e+00
  br i1 %if_cmp, label %b16, label %b54

b16:                                              ; preds = %b52, %b0
  %load_var33 = load double, ptr %i_ptr, align 8
  %load_tag34 = load i32, ptr %i_tag_ptr, align 4
  %sp35 = load i32, ptr %sp, align 4
  %push_slot36 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp35
  store double %load_var33, ptr %push_slot36, align 8
  %push_tag_slot37 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp35
  store i32 %load_tag34, ptr %push_tag_slot37, align 4
  %sp_inc38 = add i32 %sp35, 1
  store i32 %sp_inc38, ptr %sp, align 4
  %sp39 = load i32, ptr %sp, align 4
  %sp_dec40 = sub i32 %sp39, 1
  store i32 %sp_dec40, ptr %sp, align 4
  %pop_slot41 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec40
  %pop_val42 = load double, ptr %pop_slot41, align 8
  %pop_tag_slot43 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec40
  %pop_tag44 = load i32, ptr %pop_tag_slot43, align 4
  %is_bool = icmp eq i32 %pop_tag44, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

b52:                                              ; preds = %print_after
  br label %b16

b54:                                              ; preds = %print_after, %b0
  %sp127 = load i32, ptr %sp, align 4
  %push_slot128 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp127
  store double 0.000000e+00, ptr %push_slot128, align 8
  %push_tag_slot129 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp127
  store i32 0, ptr %push_tag_slot129, align 4
  %sp_inc130 = add i32 %sp127, 1
  store i32 %sp_inc130, ptr %sp, align 4
  %sp131 = load i32, ptr %sp, align 4
  %sp_dec132 = sub i32 %sp131, 1
  store i32 %sp_dec132, ptr %sp, align 4
  %pop_slot133 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec132
  %pop_val134 = load double, ptr %pop_slot133, align 8
  %pop_tag_slot135 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec132
  %pop_tag136 = load i32, ptr %pop_tag_slot135, align 4
  %sp137 = load i32, ptr %sp, align 4
  %push_slot138 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp137
  store double 0.000000e+00, ptr %push_slot138, align 8
  %push_tag_slot139 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp137
  store i32 0, ptr %push_tag_slot139, align 4
  %sp_inc140 = add i32 %sp137, 1
  store i32 %sp_inc140, ptr %sp, align 4
  %sp141 = load i32, ptr %sp, align 4
  %sp_dec142 = sub i32 %sp141, 1
  store i32 %sp_dec142, ptr %sp, align 4
  %pop_slot143 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec142
  %pop_val144 = load double, ptr %pop_slot143, align 8
  %pop_tag_slot145 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec142
  %pop_tag146 = load i32, ptr %pop_tag_slot145, align 4
  store double %pop_val144, ptr %countdown_ptr, align 8
  store i32 %pop_tag146, ptr %countdown_tag_ptr, align 4
  %sp147 = load i32, ptr %sp, align 4
  %push_slot148 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp147
  store double 3.000000e+00, ptr %push_slot148, align 8
  %push_tag_slot149 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp147
  store i32 0, ptr %push_tag_slot149, align 4
  %sp_inc150 = add i32 %sp147, 1
  store i32 %sp_inc150, ptr %sp, align 4
  %sp151 = load i32, ptr %sp, align 4
  %sp_dec152 = sub i32 %sp151, 1
  store i32 %sp_dec152, ptr %sp, align 4
  %pop_slot153 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec152
  %pop_val154 = load double, ptr %pop_slot153, align 8
  %pop_tag_slot155 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec152
  %pop_tag156 = load i32, ptr %pop_tag_slot155, align 4
  %call = call double @py_fn_countdown(double %pop_val154)
  %sp157 = load i32, ptr %sp, align 4
  %push_slot158 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp157
  store double %call, ptr %push_slot158, align 8
  %push_tag_slot159 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp157
  store i32 0, ptr %push_tag_slot159, align 4
  %sp_inc160 = add i32 %sp157, 1
  store i32 %sp_inc160, ptr %sp, align 4
  %sp161 = load i32, ptr %sp, align 4
  %sp_dec162 = sub i32 %sp161, 1
  store i32 %sp_dec162, ptr %sp, align 4
  %pop_slot163 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec162
  %pop_val164 = load double, ptr %pop_slot163, align 8
  %pop_tag_slot165 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec162
  %pop_tag166 = load i32, ptr %pop_tag_slot165, align 4
  %return_value = alloca double, align 8
  store double 0.000000e+00, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

print_bool:                                       ; preds = %b16
  %bool_true = fcmp one double %pop_val42, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_dict
  %string_id = fptoui double %pop_val42 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id = fptoui double %pop_val42 to i32
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len = load i32, ptr %list_length_ptr, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict:                                       ; preds = %print_dispatch_non_list
  %print_dict_open = call i32 (ptr, ...) @printf(ptr @dict_open)
  %dict_len_id = fptoui double %pop_val42 to i32
  %dict_length_ptr = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id
  %dict_len = load i32, ptr %dict_length_ptr, align 4
  %print_dict_id = fptoui double %pop_val42 to i32
  %print_dict_i = alloca i32, align 4
  store i32 0, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_number:                                     ; preds = %print_dispatch_non_dict
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val42)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_dict_after, %print_list_after, %print_string_default, %print_false, %print_true
  %sp50 = load i32, ptr %sp, align 4
  %push_slot51 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp50
  store double 0.000000e+00, ptr %push_slot51, align 8
  %push_tag_slot52 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp50
  store i32 0, ptr %push_tag_slot52, align 4
  %sp_inc53 = add i32 %sp50, 1
  store i32 %sp_inc53, ptr %sp, align 4
  %sp54 = load i32, ptr %sp, align 4
  %sp_dec55 = sub i32 %sp54, 1
  store i32 %sp_dec55, ptr %sp, align 4
  %pop_slot56 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec55
  %pop_val57 = load double, ptr %pop_slot56, align 8
  %pop_tag_slot58 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec55
  %pop_tag59 = load i32, ptr %pop_tag_slot58, align 4
  %load_var60 = load double, ptr %i_ptr, align 8
  %load_tag61 = load i32, ptr %i_tag_ptr, align 4
  %sp62 = load i32, ptr %sp, align 4
  %push_slot63 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp62
  store double %load_var60, ptr %push_slot63, align 8
  %push_tag_slot64 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp62
  store i32 %load_tag61, ptr %push_tag_slot64, align 4
  %sp_inc65 = add i32 %sp62, 1
  store i32 %sp_inc65, ptr %sp, align 4
  %sp66 = load i32, ptr %sp, align 4
  %push_slot67 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp66
  store double 1.000000e+00, ptr %push_slot67, align 8
  %push_tag_slot68 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp66
  store i32 0, ptr %push_tag_slot68, align 4
  %sp_inc69 = add i32 %sp66, 1
  store i32 %sp_inc69, ptr %sp, align 4
  %sp70 = load i32, ptr %sp, align 4
  %sp_dec71 = sub i32 %sp70, 1
  store i32 %sp_dec71, ptr %sp, align 4
  %pop_slot72 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec71
  %pop_val73 = load double, ptr %pop_slot72, align 8
  %pop_tag_slot74 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec71
  %pop_tag75 = load i32, ptr %pop_tag_slot74, align 4
  %sp76 = load i32, ptr %sp, align 4
  %sp_dec77 = sub i32 %sp76, 1
  store i32 %sp_dec77, ptr %sp, align 4
  %pop_slot78 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec77
  %pop_val79 = load double, ptr %pop_slot78, align 8
  %pop_tag_slot80 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec77
  %pop_tag81 = load i32, ptr %pop_tag_slot80, align 4
  %fadd = fadd double %pop_val79, %pop_val73
  %sp82 = load i32, ptr %sp, align 4
  %push_slot83 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp82
  store double %fadd, ptr %push_slot83, align 8
  %push_tag_slot84 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp82
  store i32 0, ptr %push_tag_slot84, align 4
  %sp_inc85 = add i32 %sp82, 1
  store i32 %sp_inc85, ptr %sp, align 4
  %sp86 = load i32, ptr %sp, align 4
  %sp_dec87 = sub i32 %sp86, 1
  store i32 %sp_dec87, ptr %sp, align 4
  %pop_slot88 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec87
  %pop_val89 = load double, ptr %pop_slot88, align 8
  %pop_tag_slot90 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec87
  %pop_tag91 = load i32, ptr %pop_tag_slot90, align 4
  store double %pop_val89, ptr %i_ptr, align 8
  store i32 %pop_tag91, ptr %i_tag_ptr, align 4
  %load_var92 = load double, ptr %i_ptr, align 8
  %load_tag93 = load i32, ptr %i_tag_ptr, align 4
  %sp94 = load i32, ptr %sp, align 4
  %push_slot95 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp94
  store double %load_var92, ptr %push_slot95, align 8
  %push_tag_slot96 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp94
  store i32 %load_tag93, ptr %push_tag_slot96, align 4
  %sp_inc97 = add i32 %sp94, 1
  store i32 %sp_inc97, ptr %sp, align 4
  %sp98 = load i32, ptr %sp, align 4
  %push_slot99 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp98
  store double 5.000000e+00, ptr %push_slot99, align 8
  %push_tag_slot100 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp98
  store i32 0, ptr %push_tag_slot100, align 4
  %sp_inc101 = add i32 %sp98, 1
  store i32 %sp_inc101, ptr %sp, align 4
  %sp102 = load i32, ptr %sp, align 4
  %sp_dec103 = sub i32 %sp102, 1
  store i32 %sp_dec103, ptr %sp, align 4
  %pop_slot104 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec103
  %pop_val105 = load double, ptr %pop_slot104, align 8
  %pop_tag_slot106 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec103
  %pop_tag107 = load i32, ptr %pop_tag_slot106, align 4
  %sp108 = load i32, ptr %sp, align 4
  %sp_dec109 = sub i32 %sp108, 1
  store i32 %sp_dec109, ptr %sp, align 4
  %pop_slot110 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec109
  %pop_val111 = load double, ptr %pop_slot110, align 8
  %pop_tag_slot112 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec109
  %pop_tag113 = load i32, ptr %pop_tag_slot112, align 4
  %cmp114 = fcmp olt double %pop_val111, %pop_val105
  %cmp_f64115 = uitofp i1 %cmp114 to double
  %sp116 = load i32, ptr %sp, align 4
  %push_slot117 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp116
  store double %cmp_f64115, ptr %push_slot117, align 8
  %push_tag_slot118 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp116
  store i32 1, ptr %push_tag_slot118, align 4
  %sp_inc119 = add i32 %sp116, 1
  store i32 %sp_inc119, ptr %sp, align 4
  %sp120 = load i32, ptr %sp, align 4
  %sp_dec121 = sub i32 %sp120, 1
  store i32 %sp_dec121, ptr %sp, align 4
  %pop_slot122 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec121
  %pop_val123 = load double, ptr %pop_slot122, align 8
  %pop_tag_slot124 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec121
  %pop_tag125 = load i32, ptr %pop_tag_slot124, align 4
  %if_cmp126 = fcmp one double %pop_val123, 0.000000e+00
  br i1 %if_cmp126, label %b52, label %b54

print_dispatch_non_bool:                          ; preds = %b16
  %is_list = icmp eq i32 %pop_tag44, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_dict = icmp eq i32 %pop_tag44, 6
  br i1 %is_dict, label %print_dict, label %print_dispatch_non_dict

print_dispatch_non_dict:                          ; preds = %print_dispatch_non_list
  %is_string = icmp eq i32 %pop_tag44, 4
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
  %print_list_keep_going = icmp ult i32 %print_list_index, %list_len
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after

print_list_body:                                  ; preds = %print_list_cond
  %print_list_index45 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index45, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id = fptoui double %pop_val42 to i32
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i32 %print_list_index45
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i32 %print_list_index45
  %list_value = load double, ptr %list_value_ptr, align 8
  %list_tag = load i32, ptr %list_tag_ptr, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline, double %list_value)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict_cond:                                  ; preds = %print_dict_value, %print_dict
  %print_dict_index = load i32, ptr %print_dict_i, align 4
  %print_dict_keep_going = icmp ult i32 %print_dict_index, %dict_len
  br i1 %print_dict_keep_going, label %print_dict_body, label %print_dict_after

print_dict_body:                                  ; preds = %print_dict_cond
  %print_dict_index46 = load i32, ptr %print_dict_i, align 4
  %print_dict_is_first = icmp eq i32 %print_dict_index46, 0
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
  %dict_key_value_ptr = getelementptr inbounds double, ptr %dict_key_values_base, i32 %print_dict_index46
  %print_dict_key = load double, ptr %dict_key_value_ptr, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_key_tag_ptr = getelementptr inbounds i32, ptr %dict_key_tags_base, i32 %print_dict_index46
  %print_dict_key_tag = load i32, ptr %dict_key_tag_ptr, align 4
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_ptr = getelementptr inbounds double, ptr %dict_values_base, i32 %print_dict_index46
  %print_dict_value47 = load double, ptr %dict_value_ptr, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id
  %dict_value_tags_base = load ptr, ptr %dict_value_tags_slot, align 8
  %dict_value_tag_ptr = getelementptr inbounds i32, ptr %dict_value_tags_base, i32 %print_dict_index46
  %print_dict_value_tag = load i32, ptr %dict_value_tag_ptr, align 4
  %print_inline_number_call48 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.1, double %print_dict_key)
  %print_dict_colon = call i32 (ptr, ...) @printf(ptr @dict_colon)
  %print_inline_number_call49 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.2, double %print_dict_value47)
  %print_dict_current = load i32, ptr %print_dict_i, align 4
  %print_dict_next = add i32 %print_dict_current, 1
  store i32 %print_dict_next, ptr %print_dict_i, align 4
  br label %print_dict_cond

list_free_cond:                                   ; preds = %list_free_body, %b54
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index167 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot168 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index167
  %list_value_base169 = load ptr, ptr %list_value_base_slot168, align 8
  %list_tag_base_slot170 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index167
  %list_tag_base171 = load ptr, ptr %list_tag_base_slot170, align 8
  call void @free(ptr %list_value_base169)
  call void @free(ptr %list_tag_base171)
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
  %dict_free_index172 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot173 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index172
  %dict_key_values_base174 = load ptr, ptr %dict_key_values_slot173, align 8
  %dict_key_tags_slot175 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index172
  %dict_key_tags_base176 = load ptr, ptr %dict_key_tags_slot175, align 8
  %dict_values_slot177 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index172
  %dict_values_base178 = load ptr, ptr %dict_values_slot177, align 8
  %dict_value_tags_slot179 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index172
  %dict_value_tags_base180 = load ptr, ptr %dict_value_tags_slot179, align 8
  call void @free(ptr %dict_key_values_base174)
  call void @free(ptr %dict_key_tags_base176)
  call void @free(ptr %dict_values_base178)
  call void @free(ptr %dict_value_tags_base180)
  %dict_free_current = load i32, ptr %dict_free_i, align 4
  %dict_free_next = add i32 %dict_free_current, 1
  store i32 %dict_free_next, ptr %dict_free_i, align 4
  br label %dict_free_cond

dict_free_after:                                  ; preds = %dict_free_cond
  %return_value_load = load double, ptr %return_value, align 8
  ret double %return_value_load
}

define double @py_fn_countdown(double %0) {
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
  %n_ptr = alloca double, align 8
  %n_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %n_ptr, align 8
  store i32 0, ptr %n_tag_ptr, align 4
  store double %0, ptr %n_ptr, align 8
  store i32 0, ptr %n_tag_ptr, align 4
  br label %b0

b0:                                               ; preds = %entry
  %load_var = load double, ptr %n_ptr, align 8
  %load_tag = load i32, ptr %n_tag_ptr, align 4
  %sp1 = load i32, ptr %sp, align 4
  %push_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp1
  store double %load_var, ptr %push_slot, align 8
  %push_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp1
  store i32 %load_tag, ptr %push_tag_slot, align 4
  %sp_inc = add i32 %sp1, 1
  store i32 %sp_inc, ptr %sp, align 4
  %sp2 = load i32, ptr %sp, align 4
  %push_slot3 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp2
  store double 0.000000e+00, ptr %push_slot3, align 8
  %push_tag_slot4 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp2
  store i32 0, ptr %push_tag_slot4, align 4
  %sp_inc5 = add i32 %sp2, 1
  store i32 %sp_inc5, ptr %sp, align 4
  %sp6 = load i32, ptr %sp, align 4
  %sp_dec = sub i32 %sp6, 1
  store i32 %sp_dec, ptr %sp, align 4
  %pop_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec
  %pop_val = load double, ptr %pop_slot, align 8
  %pop_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec
  %pop_tag = load i32, ptr %pop_tag_slot, align 4
  %sp7 = load i32, ptr %sp, align 4
  %sp_dec8 = sub i32 %sp7, 1
  store i32 %sp_dec8, ptr %sp, align 4
  %pop_slot9 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec8
  %pop_val10 = load double, ptr %pop_slot9, align 8
  %pop_tag_slot11 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec8
  %pop_tag12 = load i32, ptr %pop_tag_slot11, align 4
  %cmp = fcmp ogt double %pop_val10, %pop_val
  %cmp_f64 = uitofp i1 %cmp to double
  %sp13 = load i32, ptr %sp, align 4
  %push_slot14 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp13
  store double %cmp_f64, ptr %push_slot14, align 8
  %push_tag_slot15 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp13
  store i32 1, ptr %push_tag_slot15, align 4
  %sp_inc16 = add i32 %sp13, 1
  store i32 %sp_inc16, ptr %sp, align 4
  %sp17 = load i32, ptr %sp, align 4
  %sp_dec18 = sub i32 %sp17, 1
  store i32 %sp_dec18, ptr %sp, align 4
  %pop_slot19 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec18
  %pop_val20 = load double, ptr %pop_slot19, align 8
  %pop_tag_slot21 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec18
  %pop_tag22 = load i32, ptr %pop_tag_slot21, align 4
  %if_cmp = fcmp one double %pop_val20, 0.000000e+00
  br i1 %if_cmp, label %b12, label %b58

b12:                                              ; preds = %b54, %b0
  %load_var23 = load double, ptr %n_ptr, align 8
  %load_tag24 = load i32, ptr %n_tag_ptr, align 4
  %sp25 = load i32, ptr %sp, align 4
  %push_slot26 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp25
  store double %load_var23, ptr %push_slot26, align 8
  %push_tag_slot27 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp25
  store i32 %load_tag24, ptr %push_tag_slot27, align 4
  %sp_inc28 = add i32 %sp25, 1
  store i32 %sp_inc28, ptr %sp, align 4
  %sp29 = load i32, ptr %sp, align 4
  %sp_dec30 = sub i32 %sp29, 1
  store i32 %sp_dec30, ptr %sp, align 4
  %pop_slot31 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec30
  %pop_val32 = load double, ptr %pop_slot31, align 8
  %pop_tag_slot33 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec30
  %pop_tag34 = load i32, ptr %pop_tag_slot33, align 4
  %is_bool = icmp eq i32 %pop_tag34, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

b54:                                              ; preds = %print_after
  br label %b12

b56:                                              ; preds = %print_after
  %return_value = alloca double, align 8
  store double 0.000000e+00, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

b58:                                              ; preds = %b0
  %return_value131 = alloca double, align 8
  store double 0.000000e+00, ptr %return_value131, align 8
  %list_free_count132 = load i32, ptr %next_list_id, align 4
  %list_free_i133 = alloca i32, align 4
  store i32 0, ptr %list_free_i133, align 4
  br label %list_free_cond134

print_bool:                                       ; preds = %b12
  %bool_true = fcmp one double %pop_val32, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_dict
  %string_id = fptoui double %pop_val32 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open.5)
  %list_len_id = fptoui double %pop_val32 to i32
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len = load i32, ptr %list_length_ptr, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict:                                       ; preds = %print_dispatch_non_list
  %print_dict_open = call i32 (ptr, ...) @printf(ptr @dict_open.9)
  %dict_len_id = fptoui double %pop_val32 to i32
  %dict_length_ptr = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id
  %dict_len = load i32, ptr %dict_length_ptr, align 4
  %print_dict_id = fptoui double %pop_val32 to i32
  %print_dict_i = alloca i32, align 4
  store i32 0, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_number:                                     ; preds = %print_dispatch_non_dict
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print.15, double %pop_val32)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_dict_after, %print_list_after, %print_string_default, %print_false, %print_true
  %sp40 = load i32, ptr %sp, align 4
  %push_slot41 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp40
  store double 0.000000e+00, ptr %push_slot41, align 8
  %push_tag_slot42 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp40
  store i32 0, ptr %push_tag_slot42, align 4
  %sp_inc43 = add i32 %sp40, 1
  store i32 %sp_inc43, ptr %sp, align 4
  %sp44 = load i32, ptr %sp, align 4
  %sp_dec45 = sub i32 %sp44, 1
  store i32 %sp_dec45, ptr %sp, align 4
  %pop_slot46 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec45
  %pop_val47 = load double, ptr %pop_slot46, align 8
  %pop_tag_slot48 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec45
  %pop_tag49 = load i32, ptr %pop_tag_slot48, align 4
  %load_var50 = load double, ptr %n_ptr, align 8
  %load_tag51 = load i32, ptr %n_tag_ptr, align 4
  %sp52 = load i32, ptr %sp, align 4
  %push_slot53 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp52
  store double %load_var50, ptr %push_slot53, align 8
  %push_tag_slot54 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp52
  store i32 %load_tag51, ptr %push_tag_slot54, align 4
  %sp_inc55 = add i32 %sp52, 1
  store i32 %sp_inc55, ptr %sp, align 4
  %sp56 = load i32, ptr %sp, align 4
  %push_slot57 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp56
  store double 1.000000e+00, ptr %push_slot57, align 8
  %push_tag_slot58 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp56
  store i32 0, ptr %push_tag_slot58, align 4
  %sp_inc59 = add i32 %sp56, 1
  store i32 %sp_inc59, ptr %sp, align 4
  %sp60 = load i32, ptr %sp, align 4
  %sp_dec61 = sub i32 %sp60, 1
  store i32 %sp_dec61, ptr %sp, align 4
  %pop_slot62 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec61
  %pop_val63 = load double, ptr %pop_slot62, align 8
  %pop_tag_slot64 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec61
  %pop_tag65 = load i32, ptr %pop_tag_slot64, align 4
  %sp66 = load i32, ptr %sp, align 4
  %sp_dec67 = sub i32 %sp66, 1
  store i32 %sp_dec67, ptr %sp, align 4
  %pop_slot68 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec67
  %pop_val69 = load double, ptr %pop_slot68, align 8
  %pop_tag_slot70 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec67
  %pop_tag71 = load i32, ptr %pop_tag_slot70, align 4
  %fsub = fsub double %pop_val69, %pop_val63
  %sp72 = load i32, ptr %sp, align 4
  %push_slot73 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp72
  store double %fsub, ptr %push_slot73, align 8
  %push_tag_slot74 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp72
  store i32 0, ptr %push_tag_slot74, align 4
  %sp_inc75 = add i32 %sp72, 1
  store i32 %sp_inc75, ptr %sp, align 4
  %sp76 = load i32, ptr %sp, align 4
  %sp_dec77 = sub i32 %sp76, 1
  store i32 %sp_dec77, ptr %sp, align 4
  %pop_slot78 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec77
  %pop_val79 = load double, ptr %pop_slot78, align 8
  %pop_tag_slot80 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec77
  %pop_tag81 = load i32, ptr %pop_tag_slot80, align 4
  store double %pop_val79, ptr %n_ptr, align 8
  store i32 %pop_tag81, ptr %n_tag_ptr, align 4
  %load_var82 = load double, ptr %n_ptr, align 8
  %load_tag83 = load i32, ptr %n_tag_ptr, align 4
  %sp84 = load i32, ptr %sp, align 4
  %push_slot85 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp84
  store double %load_var82, ptr %push_slot85, align 8
  %push_tag_slot86 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp84
  store i32 %load_tag83, ptr %push_tag_slot86, align 4
  %sp_inc87 = add i32 %sp84, 1
  store i32 %sp_inc87, ptr %sp, align 4
  %sp88 = load i32, ptr %sp, align 4
  %push_slot89 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp88
  store double 0.000000e+00, ptr %push_slot89, align 8
  %push_tag_slot90 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp88
  store i32 0, ptr %push_tag_slot90, align 4
  %sp_inc91 = add i32 %sp88, 1
  store i32 %sp_inc91, ptr %sp, align 4
  %sp92 = load i32, ptr %sp, align 4
  %sp_dec93 = sub i32 %sp92, 1
  store i32 %sp_dec93, ptr %sp, align 4
  %pop_slot94 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec93
  %pop_val95 = load double, ptr %pop_slot94, align 8
  %pop_tag_slot96 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec93
  %pop_tag97 = load i32, ptr %pop_tag_slot96, align 4
  %sp98 = load i32, ptr %sp, align 4
  %sp_dec99 = sub i32 %sp98, 1
  store i32 %sp_dec99, ptr %sp, align 4
  %pop_slot100 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec99
  %pop_val101 = load double, ptr %pop_slot100, align 8
  %pop_tag_slot102 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec99
  %pop_tag103 = load i32, ptr %pop_tag_slot102, align 4
  %cmp104 = fcmp ogt double %pop_val101, %pop_val95
  %cmp_f64105 = uitofp i1 %cmp104 to double
  %sp106 = load i32, ptr %sp, align 4
  %push_slot107 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp106
  store double %cmp_f64105, ptr %push_slot107, align 8
  %push_tag_slot108 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp106
  store i32 1, ptr %push_tag_slot108, align 4
  %sp_inc109 = add i32 %sp106, 1
  store i32 %sp_inc109, ptr %sp, align 4
  %sp110 = load i32, ptr %sp, align 4
  %sp_dec111 = sub i32 %sp110, 1
  store i32 %sp_dec111, ptr %sp, align 4
  %pop_slot112 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec111
  %pop_val113 = load double, ptr %pop_slot112, align 8
  %pop_tag_slot114 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec111
  %pop_tag115 = load i32, ptr %pop_tag_slot114, align 4
  %if_cmp116 = fcmp one double %pop_val113, 0.000000e+00
  br i1 %if_cmp116, label %b54, label %b56

print_dispatch_non_bool:                          ; preds = %b12
  %is_list = icmp eq i32 %pop_tag34, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_dict = icmp eq i32 %pop_tag34, 6
  br i1 %is_dict, label %print_dict, label %print_dispatch_non_dict

print_dispatch_non_dict:                          ; preds = %print_dispatch_non_list
  %is_string = icmp eq i32 %pop_tag34, 4
  br i1 %is_string, label %print_string, label %print_number

print_true:                                       ; preds = %print_bool
  %print_true_call = call i32 (ptr, ...) @printf(ptr @true_text.3)
  br label %print_after

print_false:                                      ; preds = %print_bool
  %print_false_call = call i32 (ptr, ...) @printf(ptr @false_text.4)
  br label %print_after

print_string_default:                             ; preds = %print_string
  br label %print_after

print_list_cond:                                  ; preds = %print_list_value, %print_list
  %print_list_index = load i32, ptr %print_list_i, align 4
  %print_list_keep_going = icmp ult i32 %print_list_index, %list_len
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after

print_list_body:                                  ; preds = %print_list_cond
  %print_list_index35 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index35, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close.8)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma.6)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id = fptoui double %pop_val32 to i32
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id
  %list_value_base = load ptr, ptr %list_value_base_slot, align 8
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i32 %print_list_index35
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id
  %list_tag_base = load ptr, ptr %list_tag_base_slot, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i32 %print_list_index35
  %list_value = load double, ptr %list_value_ptr, align 8
  %list_tag = load i32, ptr %list_tag_ptr, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.7, double %list_value)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict_cond:                                  ; preds = %print_dict_value, %print_dict
  %print_dict_index = load i32, ptr %print_dict_i, align 4
  %print_dict_keep_going = icmp ult i32 %print_dict_index, %dict_len
  br i1 %print_dict_keep_going, label %print_dict_body, label %print_dict_after

print_dict_body:                                  ; preds = %print_dict_cond
  %print_dict_index36 = load i32, ptr %print_dict_i, align 4
  %print_dict_is_first = icmp eq i32 %print_dict_index36, 0
  br i1 %print_dict_is_first, label %print_dict_value, label %print_dict_comma

print_dict_after:                                 ; preds = %print_dict_cond
  %print_dict_close = call i32 (ptr, ...) @printf(ptr @dict_close.14)
  br label %print_after

print_dict_comma:                                 ; preds = %print_dict_body
  %print_dict_comma_call = call i32 (ptr, ...) @printf(ptr @dict_comma.10)
  br label %print_dict_value

print_dict_value:                                 ; preds = %print_dict_comma, %print_dict_body
  %dict_key_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %print_dict_id
  %dict_key_values_base = load ptr, ptr %dict_key_values_slot, align 8
  %dict_key_value_ptr = getelementptr inbounds double, ptr %dict_key_values_base, i32 %print_dict_index36
  %print_dict_key = load double, ptr %dict_key_value_ptr, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_key_tag_ptr = getelementptr inbounds i32, ptr %dict_key_tags_base, i32 %print_dict_index36
  %print_dict_key_tag = load i32, ptr %dict_key_tag_ptr, align 4
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_ptr = getelementptr inbounds double, ptr %dict_values_base, i32 %print_dict_index36
  %print_dict_value37 = load double, ptr %dict_value_ptr, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id
  %dict_value_tags_base = load ptr, ptr %dict_value_tags_slot, align 8
  %dict_value_tag_ptr = getelementptr inbounds i32, ptr %dict_value_tags_base, i32 %print_dict_index36
  %print_dict_value_tag = load i32, ptr %dict_value_tag_ptr, align 4
  %print_inline_number_call38 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.11, double %print_dict_key)
  %print_dict_colon = call i32 (ptr, ...) @printf(ptr @dict_colon.12)
  %print_inline_number_call39 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.13, double %print_dict_value37)
  %print_dict_current = load i32, ptr %print_dict_i, align 4
  %print_dict_next = add i32 %print_dict_current, 1
  store i32 %print_dict_next, ptr %print_dict_i, align 4
  br label %print_dict_cond

list_free_cond:                                   ; preds = %list_free_body, %b56
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index117 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot118 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index117
  %list_value_base119 = load ptr, ptr %list_value_base_slot118, align 8
  %list_tag_base_slot120 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index117
  %list_tag_base121 = load ptr, ptr %list_tag_base_slot120, align 8
  call void @free(ptr %list_value_base119)
  call void @free(ptr %list_tag_base121)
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
  %dict_free_index122 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot123 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index122
  %dict_key_values_base124 = load ptr, ptr %dict_key_values_slot123, align 8
  %dict_key_tags_slot125 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index122
  %dict_key_tags_base126 = load ptr, ptr %dict_key_tags_slot125, align 8
  %dict_values_slot127 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index122
  %dict_values_base128 = load ptr, ptr %dict_values_slot127, align 8
  %dict_value_tags_slot129 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index122
  %dict_value_tags_base130 = load ptr, ptr %dict_value_tags_slot129, align 8
  call void @free(ptr %dict_key_values_base124)
  call void @free(ptr %dict_key_tags_base126)
  call void @free(ptr %dict_values_base128)
  call void @free(ptr %dict_value_tags_base130)
  %dict_free_current = load i32, ptr %dict_free_i, align 4
  %dict_free_next = add i32 %dict_free_current, 1
  store i32 %dict_free_next, ptr %dict_free_i, align 4
  br label %dict_free_cond

dict_free_after:                                  ; preds = %dict_free_cond
  %return_value_load = load double, ptr %return_value, align 8
  ret double %return_value_load

list_free_cond134:                                ; preds = %list_free_body135, %b58
  %list_free_index137 = load i32, ptr %list_free_i133, align 4
  %list_free_keep_going138 = icmp ult i32 %list_free_index137, %list_free_count132
  br i1 %list_free_keep_going138, label %list_free_body135, label %list_free_after136

list_free_body135:                                ; preds = %list_free_cond134
  %list_free_index139 = load i32, ptr %list_free_i133, align 4
  %list_value_base_slot140 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index139
  %list_value_base141 = load ptr, ptr %list_value_base_slot140, align 8
  %list_tag_base_slot142 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index139
  %list_tag_base143 = load ptr, ptr %list_tag_base_slot142, align 8
  call void @free(ptr %list_value_base141)
  call void @free(ptr %list_tag_base143)
  %list_free_current144 = load i32, ptr %list_free_i133, align 4
  %list_free_next145 = add i32 %list_free_current144, 1
  store i32 %list_free_next145, ptr %list_free_i133, align 4
  br label %list_free_cond134

list_free_after136:                               ; preds = %list_free_cond134
  %dict_free_count146 = load i32, ptr %next_dict_id, align 4
  %dict_free_i147 = alloca i32, align 4
  store i32 0, ptr %dict_free_i147, align 4
  br label %dict_free_cond148

dict_free_cond148:                                ; preds = %dict_free_body149, %list_free_after136
  %dict_free_index151 = load i32, ptr %dict_free_i147, align 4
  %dict_free_keep_going152 = icmp ult i32 %dict_free_index151, %dict_free_count146
  br i1 %dict_free_keep_going152, label %dict_free_body149, label %dict_free_after150

dict_free_body149:                                ; preds = %dict_free_cond148
  %dict_free_index153 = load i32, ptr %dict_free_i147, align 4
  %dict_key_values_slot154 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index153
  %dict_key_values_base155 = load ptr, ptr %dict_key_values_slot154, align 8
  %dict_key_tags_slot156 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index153
  %dict_key_tags_base157 = load ptr, ptr %dict_key_tags_slot156, align 8
  %dict_values_slot158 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index153
  %dict_values_base159 = load ptr, ptr %dict_values_slot158, align 8
  %dict_value_tags_slot160 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index153
  %dict_value_tags_base161 = load ptr, ptr %dict_value_tags_slot160, align 8
  call void @free(ptr %dict_key_values_base155)
  call void @free(ptr %dict_key_tags_base157)
  call void @free(ptr %dict_values_base159)
  call void @free(ptr %dict_value_tags_base161)
  %dict_free_current162 = load i32, ptr %dict_free_i147, align 4
  %dict_free_next163 = add i32 %dict_free_current162, 1
  store i32 %dict_free_next163, ptr %dict_free_i147, align 4
  br label %dict_free_cond148

dict_free_after150:                               ; preds = %dict_free_cond148
  %return_value_load164 = load double, ptr %return_value131, align 8
  ret double %return_value_load164
}

define i32 @main() {
entry:
  %py_main_ret = call double @py_main()
  ret i32 0
}

attributes #0 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
