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
  %bool_ptr = alloca double, align 8
  %bool_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %bool_ptr, align 8
  store i32 0, ptr %bool_tag_ptr, align 4
  %bool2_ptr = alloca double, align 8
  %bool2_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %bool2_ptr, align 8
  store i32 0, ptr %bool2_tag_ptr, align 4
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
  store double %pop_val10, ptr %bool_ptr, align 8
  store i32 %pop_tag12, ptr %bool_tag_ptr, align 4
  %sp13 = load i32, ptr %sp, align 4
  %push_slot14 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp13
  store double 0.000000e+00, ptr %push_slot14, align 8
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
  %sp23 = load i32, ptr %sp, align 4
  %push_slot24 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp23
  store double 0.000000e+00, ptr %push_slot24, align 8
  %push_tag_slot25 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp23
  store i32 0, ptr %push_tag_slot25, align 4
  %sp_inc26 = add i32 %sp23, 1
  store i32 %sp_inc26, ptr %sp, align 4
  %sp27 = load i32, ptr %sp, align 4
  %sp_dec28 = sub i32 %sp27, 1
  store i32 %sp_dec28, ptr %sp, align 4
  %pop_slot29 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec28
  %pop_val30 = load double, ptr %pop_slot29, align 8
  %pop_tag_slot31 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec28
  %pop_tag32 = load i32, ptr %pop_tag_slot31, align 4
  store double %pop_val30, ptr %bool2_ptr, align 8
  store i32 %pop_tag32, ptr %bool2_tag_ptr, align 4
  %call = call double @py_fn_bool()
  %sp33 = load i32, ptr %sp, align 4
  %push_slot34 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp33
  store double %call, ptr %push_slot34, align 8
  %push_tag_slot35 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp33
  store i32 1, ptr %push_tag_slot35, align 4
  %sp_inc36 = add i32 %sp33, 1
  store i32 %sp_inc36, ptr %sp, align 4
  %sp37 = load i32, ptr %sp, align 4
  %sp_dec38 = sub i32 %sp37, 1
  store i32 %sp_dec38, ptr %sp, align 4
  %pop_slot39 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec38
  %pop_val40 = load double, ptr %pop_slot39, align 8
  %pop_tag_slot41 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec38
  %pop_tag42 = load i32, ptr %pop_tag_slot41, align 4
  %is_bool = icmp eq i32 %pop_tag42, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

print_bool:                                       ; preds = %b0
  %bool_true = fcmp one double %pop_val40, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_list
  %string_id = fptoui double %pop_val40 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id = fptoui double %pop_val40 to i32
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len = load i32, ptr %list_length_ptr, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_number:                                     ; preds = %print_dispatch_non_list
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val40)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_list_after, %print_string_default, %print_false, %print_true
  %sp44 = load i32, ptr %sp, align 4
  %push_slot45 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp44
  store double 0.000000e+00, ptr %push_slot45, align 8
  %push_tag_slot46 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp44
  store i32 0, ptr %push_tag_slot46, align 4
  %sp_inc47 = add i32 %sp44, 1
  store i32 %sp_inc47, ptr %sp, align 4
  %sp48 = load i32, ptr %sp, align 4
  %sp_dec49 = sub i32 %sp48, 1
  store i32 %sp_dec49, ptr %sp, align 4
  %pop_slot50 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec49
  %pop_val51 = load double, ptr %pop_slot50, align 8
  %pop_tag_slot52 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec49
  %pop_tag53 = load i32, ptr %pop_tag_slot52, align 4
  %call54 = call double @py_fn_bool2()
  %sp55 = load i32, ptr %sp, align 4
  %push_slot56 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp55
  store double %call54, ptr %push_slot56, align 8
  %push_tag_slot57 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp55
  store i32 1, ptr %push_tag_slot57, align 4
  %sp_inc58 = add i32 %sp55, 1
  store i32 %sp_inc58, ptr %sp, align 4
  %sp59 = load i32, ptr %sp, align 4
  %sp_dec60 = sub i32 %sp59, 1
  store i32 %sp_dec60, ptr %sp, align 4
  %pop_slot61 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec60
  %pop_val62 = load double, ptr %pop_slot61, align 8
  %pop_tag_slot63 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec60
  %pop_tag64 = load i32, ptr %pop_tag_slot63, align 4
  %is_bool70 = icmp eq i32 %pop_tag64, 1
  br i1 %is_bool70, label %print_bool65, label %print_dispatch_non_bool71

print_dispatch_non_bool:                          ; preds = %b0
  %is_list = icmp eq i32 %pop_tag42, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_string = icmp eq i32 %pop_tag42, 4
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
  %print_list_index43 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index43, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id = fptoui double %pop_val40 to i32
  %list_value_ptr = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id, i32 %print_list_index43
  %list_tag_ptr = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id, i32 %print_list_index43
  %list_value = load double, ptr %list_value_ptr, align 8
  %list_tag = load i32, ptr %list_tag_ptr, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline, double %list_value)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond

print_bool65:                                     ; preds = %print_after
  %bool_true75 = fcmp one double %pop_val62, 0.000000e+00
  br i1 %bool_true75, label %print_true76, label %print_false77

print_string66:                                   ; preds = %print_dispatch_non_list73
  %string_id80 = fptoui double %pop_val62 to i32
  switch i32 %string_id80, label %print_string_default81 [
  ]

print_list67:                                     ; preds = %print_dispatch_non_bool71
  %print_list_open82 = call i32 (ptr, ...) @printf(ptr @list_open.3)
  %list_len_id83 = fptoui double %pop_val62 to i32
  %list_length_ptr84 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id83
  %list_len85 = load i32, ptr %list_length_ptr84, align 4
  %print_list_i86 = alloca i32, align 4
  store i32 0, ptr %print_list_i86, align 4
  br label %print_list_cond87

print_number68:                                   ; preds = %print_dispatch_non_list73
  %print_number_call106 = call i32 (ptr, ...) @printf(ptr @fmt_print.7, double %pop_val62)
  br label %print_after69

print_after69:                                    ; preds = %print_number68, %print_list_after89, %print_string_default81, %print_false77, %print_true76
  %sp107 = load i32, ptr %sp, align 4
  %push_slot108 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp107
  store double 0.000000e+00, ptr %push_slot108, align 8
  %push_tag_slot109 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp107
  store i32 0, ptr %push_tag_slot109, align 4
  %sp_inc110 = add i32 %sp107, 1
  store i32 %sp_inc110, ptr %sp, align 4
  %sp111 = load i32, ptr %sp, align 4
  %sp_dec112 = sub i32 %sp111, 1
  store i32 %sp_dec112, ptr %sp, align 4
  %pop_slot113 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec112
  %pop_val114 = load double, ptr %pop_slot113, align 8
  %pop_tag_slot115 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec112
  %pop_tag116 = load i32, ptr %pop_tag_slot115, align 4
  ret double 0.000000e+00

print_dispatch_non_bool71:                        ; preds = %print_after
  %is_list72 = icmp eq i32 %pop_tag64, 5
  br i1 %is_list72, label %print_list67, label %print_dispatch_non_list73

print_dispatch_non_list73:                        ; preds = %print_dispatch_non_bool71
  %is_string74 = icmp eq i32 %pop_tag64, 4
  br i1 %is_string74, label %print_string66, label %print_number68

print_true76:                                     ; preds = %print_bool65
  %print_true_call78 = call i32 (ptr, ...) @printf(ptr @true_text.1)
  br label %print_after69

print_false77:                                    ; preds = %print_bool65
  %print_false_call79 = call i32 (ptr, ...) @printf(ptr @false_text.2)
  br label %print_after69

print_string_default81:                           ; preds = %print_string66
  br label %print_after69

print_list_cond87:                                ; preds = %print_list_value95, %print_list67
  %print_list_index90 = load i32, ptr %print_list_i86, align 4
  %print_list_keep_going91 = icmp ult i32 %print_list_index90, %list_len85
  br i1 %print_list_keep_going91, label %print_list_body88, label %print_list_after89

print_list_body88:                                ; preds = %print_list_cond87
  %print_list_index92 = load i32, ptr %print_list_i86, align 4
  %print_list_is_first93 = icmp eq i32 %print_list_index92, 0
  br i1 %print_list_is_first93, label %print_list_value95, label %print_list_comma94

print_list_after89:                               ; preds = %print_list_cond87
  %print_list_close105 = call i32 (ptr, ...) @printf(ptr @list_close.6)
  br label %print_after69

print_list_comma94:                               ; preds = %print_list_body88
  %print_list_comma_call96 = call i32 (ptr, ...) @printf(ptr @list_comma.4)
  br label %print_list_value95

print_list_value95:                               ; preds = %print_list_comma94, %print_list_body88
  %list_load_id97 = fptoui double %pop_val62 to i32
  %list_value_ptr98 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id97, i32 %print_list_index92
  %list_tag_ptr99 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id97, i32 %print_list_index92
  %list_value100 = load double, ptr %list_value_ptr98, align 8
  %list_tag101 = load i32, ptr %list_tag_ptr99, align 4
  %print_inline_number_call102 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.5, double %list_value100)
  %print_list_current103 = load i32, ptr %print_list_i86, align 4
  %print_list_next104 = add i32 %print_list_current103, 1
  store i32 %print_list_next104, ptr %print_list_i86, align 4
  br label %print_list_cond87
}

define double @py_fn_bool() {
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
  br label %b0

b0:                                               ; preds = %entry
  ret double 1.000000e+00
}

define double @py_fn_bool2() {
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
  br label %b0

b0:                                               ; preds = %entry
  ret double 0.000000e+00
}

define i32 @main() {
entry:
  %py_main_ret = call double @py_main()
  ret i32 0
}

attributes #0 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
