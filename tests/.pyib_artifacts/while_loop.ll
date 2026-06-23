; ModuleID = 'pyib'
source_filename = "pyib"

@true_text = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@list_open = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@fmt_print = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1
@true_text.1 = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text.2 = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@list_open.3 = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma.4 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.5 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close.6 = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@fmt_print.7 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.floor.f64(double) #0

declare i32 @printf(ptr, ...)

declare void @exit(i32)

define double @py_main() {
entry:
  %stack = alloca [1024 x double], align 8
  %stack_tags = alloca [1024 x i32], align 4
  %sp = alloca i32, align 4
  %list_values = alloca [16 x [32 x double]], align 8
  %list_tags = alloca [16 x [32 x i32]], align 4
  %list_lengths = alloca [16 x i32], align 4
  %next_list_id = alloca i32, align 4
  store i32 0, ptr %sp, align 4
  store i32 0, ptr %next_list_id, align 4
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
  %sp123 = load i32, ptr %sp, align 4
  %push_slot124 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp123
  store double 0.000000e+00, ptr %push_slot124, align 8
  %push_tag_slot125 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp123
  store i32 0, ptr %push_tag_slot125, align 4
  %sp_inc126 = add i32 %sp123, 1
  store i32 %sp_inc126, ptr %sp, align 4
  %sp127 = load i32, ptr %sp, align 4
  %sp_dec128 = sub i32 %sp127, 1
  store i32 %sp_dec128, ptr %sp, align 4
  %pop_slot129 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec128
  %pop_val130 = load double, ptr %pop_slot129, align 8
  %pop_tag_slot131 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec128
  %pop_tag132 = load i32, ptr %pop_tag_slot131, align 4
  %sp133 = load i32, ptr %sp, align 4
  %push_slot134 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp133
  store double 0.000000e+00, ptr %push_slot134, align 8
  %push_tag_slot135 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp133
  store i32 0, ptr %push_tag_slot135, align 4
  %sp_inc136 = add i32 %sp133, 1
  store i32 %sp_inc136, ptr %sp, align 4
  %sp137 = load i32, ptr %sp, align 4
  %sp_dec138 = sub i32 %sp137, 1
  store i32 %sp_dec138, ptr %sp, align 4
  %pop_slot139 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec138
  %pop_val140 = load double, ptr %pop_slot139, align 8
  %pop_tag_slot141 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec138
  %pop_tag142 = load i32, ptr %pop_tag_slot141, align 4
  store double %pop_val140, ptr %countdown_ptr, align 8
  store i32 %pop_tag142, ptr %countdown_tag_ptr, align 4
  %sp143 = load i32, ptr %sp, align 4
  %push_slot144 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp143
  store double 3.000000e+00, ptr %push_slot144, align 8
  %push_tag_slot145 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp143
  store i32 0, ptr %push_tag_slot145, align 4
  %sp_inc146 = add i32 %sp143, 1
  store i32 %sp_inc146, ptr %sp, align 4
  %sp147 = load i32, ptr %sp, align 4
  %sp_dec148 = sub i32 %sp147, 1
  store i32 %sp_dec148, ptr %sp, align 4
  %pop_slot149 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec148
  %pop_val150 = load double, ptr %pop_slot149, align 8
  %pop_tag_slot151 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec148
  %pop_tag152 = load i32, ptr %pop_tag_slot151, align 4
  %call = call double @py_fn_countdown(double %pop_val150)
  %sp153 = load i32, ptr %sp, align 4
  %push_slot154 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp153
  store double %call, ptr %push_slot154, align 8
  %push_tag_slot155 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp153
  store i32 0, ptr %push_tag_slot155, align 4
  %sp_inc156 = add i32 %sp153, 1
  store i32 %sp_inc156, ptr %sp, align 4
  %sp157 = load i32, ptr %sp, align 4
  %sp_dec158 = sub i32 %sp157, 1
  store i32 %sp_dec158, ptr %sp, align 4
  %pop_slot159 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec158
  %pop_val160 = load double, ptr %pop_slot159, align 8
  %pop_tag_slot161 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec158
  %pop_tag162 = load i32, ptr %pop_tag_slot161, align 4
  ret double 0.000000e+00

print_bool:                                       ; preds = %b16
  %bool_true = fcmp one double %pop_val42, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_list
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

print_number:                                     ; preds = %print_dispatch_non_list
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val42)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_list_after, %print_string_default, %print_false, %print_true
  %sp46 = load i32, ptr %sp, align 4
  %push_slot47 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp46
  store double 0.000000e+00, ptr %push_slot47, align 8
  %push_tag_slot48 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp46
  store i32 0, ptr %push_tag_slot48, align 4
  %sp_inc49 = add i32 %sp46, 1
  store i32 %sp_inc49, ptr %sp, align 4
  %sp50 = load i32, ptr %sp, align 4
  %sp_dec51 = sub i32 %sp50, 1
  store i32 %sp_dec51, ptr %sp, align 4
  %pop_slot52 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec51
  %pop_val53 = load double, ptr %pop_slot52, align 8
  %pop_tag_slot54 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec51
  %pop_tag55 = load i32, ptr %pop_tag_slot54, align 4
  %load_var56 = load double, ptr %i_ptr, align 8
  %load_tag57 = load i32, ptr %i_tag_ptr, align 4
  %sp58 = load i32, ptr %sp, align 4
  %push_slot59 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp58
  store double %load_var56, ptr %push_slot59, align 8
  %push_tag_slot60 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp58
  store i32 %load_tag57, ptr %push_tag_slot60, align 4
  %sp_inc61 = add i32 %sp58, 1
  store i32 %sp_inc61, ptr %sp, align 4
  %sp62 = load i32, ptr %sp, align 4
  %push_slot63 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp62
  store double 1.000000e+00, ptr %push_slot63, align 8
  %push_tag_slot64 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp62
  store i32 0, ptr %push_tag_slot64, align 4
  %sp_inc65 = add i32 %sp62, 1
  store i32 %sp_inc65, ptr %sp, align 4
  %sp66 = load i32, ptr %sp, align 4
  %sp_dec67 = sub i32 %sp66, 1
  store i32 %sp_dec67, ptr %sp, align 4
  %pop_slot68 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec67
  %pop_val69 = load double, ptr %pop_slot68, align 8
  %pop_tag_slot70 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec67
  %pop_tag71 = load i32, ptr %pop_tag_slot70, align 4
  %sp72 = load i32, ptr %sp, align 4
  %sp_dec73 = sub i32 %sp72, 1
  store i32 %sp_dec73, ptr %sp, align 4
  %pop_slot74 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec73
  %pop_val75 = load double, ptr %pop_slot74, align 8
  %pop_tag_slot76 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec73
  %pop_tag77 = load i32, ptr %pop_tag_slot76, align 4
  %fadd = fadd double %pop_val75, %pop_val69
  %sp78 = load i32, ptr %sp, align 4
  %push_slot79 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp78
  store double %fadd, ptr %push_slot79, align 8
  %push_tag_slot80 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp78
  store i32 0, ptr %push_tag_slot80, align 4
  %sp_inc81 = add i32 %sp78, 1
  store i32 %sp_inc81, ptr %sp, align 4
  %sp82 = load i32, ptr %sp, align 4
  %sp_dec83 = sub i32 %sp82, 1
  store i32 %sp_dec83, ptr %sp, align 4
  %pop_slot84 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec83
  %pop_val85 = load double, ptr %pop_slot84, align 8
  %pop_tag_slot86 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec83
  %pop_tag87 = load i32, ptr %pop_tag_slot86, align 4
  store double %pop_val85, ptr %i_ptr, align 8
  store i32 %pop_tag87, ptr %i_tag_ptr, align 4
  %load_var88 = load double, ptr %i_ptr, align 8
  %load_tag89 = load i32, ptr %i_tag_ptr, align 4
  %sp90 = load i32, ptr %sp, align 4
  %push_slot91 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp90
  store double %load_var88, ptr %push_slot91, align 8
  %push_tag_slot92 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp90
  store i32 %load_tag89, ptr %push_tag_slot92, align 4
  %sp_inc93 = add i32 %sp90, 1
  store i32 %sp_inc93, ptr %sp, align 4
  %sp94 = load i32, ptr %sp, align 4
  %push_slot95 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp94
  store double 5.000000e+00, ptr %push_slot95, align 8
  %push_tag_slot96 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp94
  store i32 0, ptr %push_tag_slot96, align 4
  %sp_inc97 = add i32 %sp94, 1
  store i32 %sp_inc97, ptr %sp, align 4
  %sp98 = load i32, ptr %sp, align 4
  %sp_dec99 = sub i32 %sp98, 1
  store i32 %sp_dec99, ptr %sp, align 4
  %pop_slot100 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec99
  %pop_val101 = load double, ptr %pop_slot100, align 8
  %pop_tag_slot102 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec99
  %pop_tag103 = load i32, ptr %pop_tag_slot102, align 4
  %sp104 = load i32, ptr %sp, align 4
  %sp_dec105 = sub i32 %sp104, 1
  store i32 %sp_dec105, ptr %sp, align 4
  %pop_slot106 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec105
  %pop_val107 = load double, ptr %pop_slot106, align 8
  %pop_tag_slot108 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec105
  %pop_tag109 = load i32, ptr %pop_tag_slot108, align 4
  %cmp110 = fcmp olt double %pop_val107, %pop_val101
  %cmp_f64111 = uitofp i1 %cmp110 to double
  %sp112 = load i32, ptr %sp, align 4
  %push_slot113 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp112
  store double %cmp_f64111, ptr %push_slot113, align 8
  %push_tag_slot114 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp112
  store i32 1, ptr %push_tag_slot114, align 4
  %sp_inc115 = add i32 %sp112, 1
  store i32 %sp_inc115, ptr %sp, align 4
  %sp116 = load i32, ptr %sp, align 4
  %sp_dec117 = sub i32 %sp116, 1
  store i32 %sp_dec117, ptr %sp, align 4
  %pop_slot118 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec117
  %pop_val119 = load double, ptr %pop_slot118, align 8
  %pop_tag_slot120 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec117
  %pop_tag121 = load i32, ptr %pop_tag_slot120, align 4
  %if_cmp122 = fcmp one double %pop_val119, 0.000000e+00
  br i1 %if_cmp122, label %b52, label %b54

print_dispatch_non_bool:                          ; preds = %b16
  %is_list = icmp eq i32 %pop_tag44, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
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
  %list_value_ptr = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id, i32 %print_list_index45
  %list_tag_ptr = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id, i32 %print_list_index45
  %list_value = load double, ptr %list_value_ptr, align 8
  %list_tag = load i32, ptr %list_tag_ptr, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline, double %list_value)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond
}

define double @py_fn_countdown(double %0) {
entry:
  %stack = alloca [1024 x double], align 8
  %stack_tags = alloca [1024 x i32], align 4
  %sp = alloca i32, align 4
  %list_values = alloca [16 x [32 x double]], align 8
  %list_tags = alloca [16 x [32 x i32]], align 4
  %list_lengths = alloca [16 x i32], align 4
  %next_list_id = alloca i32, align 4
  store i32 0, ptr %sp, align 4
  store i32 0, ptr %next_list_id, align 4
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
  ret double 0.000000e+00

b58:                                              ; preds = %b0
  ret double 0.000000e+00

print_bool:                                       ; preds = %b12
  %bool_true = fcmp one double %pop_val32, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_list
  %string_id = fptoui double %pop_val32 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open.3)
  %list_len_id = fptoui double %pop_val32 to i32
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len = load i32, ptr %list_length_ptr, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_number:                                     ; preds = %print_dispatch_non_list
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print.7, double %pop_val32)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_list_after, %print_string_default, %print_false, %print_true
  %sp36 = load i32, ptr %sp, align 4
  %push_slot37 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp36
  store double 0.000000e+00, ptr %push_slot37, align 8
  %push_tag_slot38 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp36
  store i32 0, ptr %push_tag_slot38, align 4
  %sp_inc39 = add i32 %sp36, 1
  store i32 %sp_inc39, ptr %sp, align 4
  %sp40 = load i32, ptr %sp, align 4
  %sp_dec41 = sub i32 %sp40, 1
  store i32 %sp_dec41, ptr %sp, align 4
  %pop_slot42 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec41
  %pop_val43 = load double, ptr %pop_slot42, align 8
  %pop_tag_slot44 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec41
  %pop_tag45 = load i32, ptr %pop_tag_slot44, align 4
  %load_var46 = load double, ptr %n_ptr, align 8
  %load_tag47 = load i32, ptr %n_tag_ptr, align 4
  %sp48 = load i32, ptr %sp, align 4
  %push_slot49 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp48
  store double %load_var46, ptr %push_slot49, align 8
  %push_tag_slot50 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp48
  store i32 %load_tag47, ptr %push_tag_slot50, align 4
  %sp_inc51 = add i32 %sp48, 1
  store i32 %sp_inc51, ptr %sp, align 4
  %sp52 = load i32, ptr %sp, align 4
  %push_slot53 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp52
  store double 1.000000e+00, ptr %push_slot53, align 8
  %push_tag_slot54 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp52
  store i32 0, ptr %push_tag_slot54, align 4
  %sp_inc55 = add i32 %sp52, 1
  store i32 %sp_inc55, ptr %sp, align 4
  %sp56 = load i32, ptr %sp, align 4
  %sp_dec57 = sub i32 %sp56, 1
  store i32 %sp_dec57, ptr %sp, align 4
  %pop_slot58 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec57
  %pop_val59 = load double, ptr %pop_slot58, align 8
  %pop_tag_slot60 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec57
  %pop_tag61 = load i32, ptr %pop_tag_slot60, align 4
  %sp62 = load i32, ptr %sp, align 4
  %sp_dec63 = sub i32 %sp62, 1
  store i32 %sp_dec63, ptr %sp, align 4
  %pop_slot64 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec63
  %pop_val65 = load double, ptr %pop_slot64, align 8
  %pop_tag_slot66 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec63
  %pop_tag67 = load i32, ptr %pop_tag_slot66, align 4
  %fsub = fsub double %pop_val65, %pop_val59
  %sp68 = load i32, ptr %sp, align 4
  %push_slot69 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp68
  store double %fsub, ptr %push_slot69, align 8
  %push_tag_slot70 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp68
  store i32 0, ptr %push_tag_slot70, align 4
  %sp_inc71 = add i32 %sp68, 1
  store i32 %sp_inc71, ptr %sp, align 4
  %sp72 = load i32, ptr %sp, align 4
  %sp_dec73 = sub i32 %sp72, 1
  store i32 %sp_dec73, ptr %sp, align 4
  %pop_slot74 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec73
  %pop_val75 = load double, ptr %pop_slot74, align 8
  %pop_tag_slot76 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec73
  %pop_tag77 = load i32, ptr %pop_tag_slot76, align 4
  store double %pop_val75, ptr %n_ptr, align 8
  store i32 %pop_tag77, ptr %n_tag_ptr, align 4
  %load_var78 = load double, ptr %n_ptr, align 8
  %load_tag79 = load i32, ptr %n_tag_ptr, align 4
  %sp80 = load i32, ptr %sp, align 4
  %push_slot81 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp80
  store double %load_var78, ptr %push_slot81, align 8
  %push_tag_slot82 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp80
  store i32 %load_tag79, ptr %push_tag_slot82, align 4
  %sp_inc83 = add i32 %sp80, 1
  store i32 %sp_inc83, ptr %sp, align 4
  %sp84 = load i32, ptr %sp, align 4
  %push_slot85 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp84
  store double 0.000000e+00, ptr %push_slot85, align 8
  %push_tag_slot86 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp84
  store i32 0, ptr %push_tag_slot86, align 4
  %sp_inc87 = add i32 %sp84, 1
  store i32 %sp_inc87, ptr %sp, align 4
  %sp88 = load i32, ptr %sp, align 4
  %sp_dec89 = sub i32 %sp88, 1
  store i32 %sp_dec89, ptr %sp, align 4
  %pop_slot90 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec89
  %pop_val91 = load double, ptr %pop_slot90, align 8
  %pop_tag_slot92 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec89
  %pop_tag93 = load i32, ptr %pop_tag_slot92, align 4
  %sp94 = load i32, ptr %sp, align 4
  %sp_dec95 = sub i32 %sp94, 1
  store i32 %sp_dec95, ptr %sp, align 4
  %pop_slot96 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec95
  %pop_val97 = load double, ptr %pop_slot96, align 8
  %pop_tag_slot98 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec95
  %pop_tag99 = load i32, ptr %pop_tag_slot98, align 4
  %cmp100 = fcmp ogt double %pop_val97, %pop_val91
  %cmp_f64101 = uitofp i1 %cmp100 to double
  %sp102 = load i32, ptr %sp, align 4
  %push_slot103 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp102
  store double %cmp_f64101, ptr %push_slot103, align 8
  %push_tag_slot104 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp102
  store i32 1, ptr %push_tag_slot104, align 4
  %sp_inc105 = add i32 %sp102, 1
  store i32 %sp_inc105, ptr %sp, align 4
  %sp106 = load i32, ptr %sp, align 4
  %sp_dec107 = sub i32 %sp106, 1
  store i32 %sp_dec107, ptr %sp, align 4
  %pop_slot108 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec107
  %pop_val109 = load double, ptr %pop_slot108, align 8
  %pop_tag_slot110 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec107
  %pop_tag111 = load i32, ptr %pop_tag_slot110, align 4
  %if_cmp112 = fcmp one double %pop_val109, 0.000000e+00
  br i1 %if_cmp112, label %b54, label %b56

print_dispatch_non_bool:                          ; preds = %b12
  %is_list = icmp eq i32 %pop_tag34, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_string = icmp eq i32 %pop_tag34, 4
  br i1 %is_string, label %print_string, label %print_number

print_true:                                       ; preds = %print_bool
  %print_true_call = call i32 (ptr, ...) @printf(ptr @true_text.1)
  br label %print_after

print_false:                                      ; preds = %print_bool
  %print_false_call = call i32 (ptr, ...) @printf(ptr @false_text.2)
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
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close.6)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma.4)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id = fptoui double %pop_val32 to i32
  %list_value_ptr = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id, i32 %print_list_index35
  %list_tag_ptr = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id, i32 %print_list_index35
  %list_value = load double, ptr %list_value_ptr, align 8
  %list_tag = load i32, ptr %list_tag_ptr, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.5, double %list_value)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond
}

define i32 @main() {
entry:
  %py_main_ret = call double @py_main()
  ret i32 0
}

attributes #0 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
