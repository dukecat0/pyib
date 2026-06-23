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
@true_text.8 = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text.9 = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@list_open.10 = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma.11 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.12 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close.13 = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@fmt_print.14 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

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
  %grid_ptr = alloca double, align 8
  %grid_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %grid_ptr, align 8
  store i32 0, ptr %grid_tag_ptr, align 4
  %row_ptr = alloca double, align 8
  %row_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %row_ptr, align 8
  store i32 0, ptr %row_tag_ptr, align 4
  %row_sums_ptr = alloca double, align 8
  %row_sums_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %row_sums_ptr, align 8
  store i32 0, ptr %row_sums_tag_ptr, align 4
  %s_ptr = alloca double, align 8
  %s_tag_ptr = alloca i32, align 4
  store double 0.000000e+00, ptr %s_ptr, align 8
  store i32 0, ptr %s_tag_ptr, align 4
  br label %b0

b0:                                               ; preds = %entry
  %sp1 = load i32, ptr %sp, align 4
  %push_slot = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp1
  store double 1.000000e+00, ptr %push_slot, align 8
  %push_tag_slot = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp1
  store i32 0, ptr %push_tag_slot, align 4
  %sp_inc = add i32 %sp1, 1
  store i32 %sp_inc, ptr %sp, align 4
  %sp2 = load i32, ptr %sp, align 4
  %push_slot3 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp2
  store double 2.000000e+00, ptr %push_slot3, align 8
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
  %list_id = load i32, ptr %next_list_id, align 4
  %next_list_id13 = add i32 %list_id, 1
  store i32 %next_list_id13, ptr %next_list_id, align 4
  %list_length_ptr = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_id
  store i32 0, ptr %list_length_ptr, align 4
  %list_id_f64 = uitofp i32 %list_id to double
  %append_list_id = fptoui double %list_id_f64 to i32
  %list_length_ptr14 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id
  %list_len = load i32, ptr %list_length_ptr14, align 4
  %list_store_id = fptoui double %list_id_f64 to i32
  %list_value_ptr = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id, i32 %list_len
  %list_tag_ptr = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id, i32 %list_len
  store double %pop_val10, ptr %list_value_ptr, align 8
  store i32 %pop_tag12, ptr %list_tag_ptr, align 4
  %list_len_inc = add i32 %list_len, 1
  store i32 %list_len_inc, ptr %list_length_ptr14, align 4
  %append_list_id15 = fptoui double %list_id_f64 to i32
  %list_length_ptr16 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id15
  %list_len17 = load i32, ptr %list_length_ptr16, align 4
  %list_store_id18 = fptoui double %list_id_f64 to i32
  %list_value_ptr19 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id18, i32 %list_len17
  %list_tag_ptr20 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id18, i32 %list_len17
  store double %pop_val, ptr %list_value_ptr19, align 8
  store i32 %pop_tag, ptr %list_tag_ptr20, align 4
  %list_len_inc21 = add i32 %list_len17, 1
  store i32 %list_len_inc21, ptr %list_length_ptr16, align 4
  %sp22 = load i32, ptr %sp, align 4
  %push_slot23 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp22
  store double %list_id_f64, ptr %push_slot23, align 8
  %push_tag_slot24 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp22
  store i32 5, ptr %push_tag_slot24, align 4
  %sp_inc25 = add i32 %sp22, 1
  store i32 %sp_inc25, ptr %sp, align 4
  %sp26 = load i32, ptr %sp, align 4
  %push_slot27 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp26
  store double 3.000000e+00, ptr %push_slot27, align 8
  %push_tag_slot28 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp26
  store i32 0, ptr %push_tag_slot28, align 4
  %sp_inc29 = add i32 %sp26, 1
  store i32 %sp_inc29, ptr %sp, align 4
  %sp30 = load i32, ptr %sp, align 4
  %push_slot31 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp30
  store double 4.000000e+00, ptr %push_slot31, align 8
  %push_tag_slot32 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp30
  store i32 0, ptr %push_tag_slot32, align 4
  %sp_inc33 = add i32 %sp30, 1
  store i32 %sp_inc33, ptr %sp, align 4
  %sp34 = load i32, ptr %sp, align 4
  %sp_dec35 = sub i32 %sp34, 1
  store i32 %sp_dec35, ptr %sp, align 4
  %pop_slot36 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec35
  %pop_val37 = load double, ptr %pop_slot36, align 8
  %pop_tag_slot38 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec35
  %pop_tag39 = load i32, ptr %pop_tag_slot38, align 4
  %sp40 = load i32, ptr %sp, align 4
  %sp_dec41 = sub i32 %sp40, 1
  store i32 %sp_dec41, ptr %sp, align 4
  %pop_slot42 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec41
  %pop_val43 = load double, ptr %pop_slot42, align 8
  %pop_tag_slot44 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec41
  %pop_tag45 = load i32, ptr %pop_tag_slot44, align 4
  %list_id46 = load i32, ptr %next_list_id, align 4
  %next_list_id47 = add i32 %list_id46, 1
  store i32 %next_list_id47, ptr %next_list_id, align 4
  %list_length_ptr48 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_id46
  store i32 0, ptr %list_length_ptr48, align 4
  %list_id_f6449 = uitofp i32 %list_id46 to double
  %append_list_id50 = fptoui double %list_id_f6449 to i32
  %list_length_ptr51 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id50
  %list_len52 = load i32, ptr %list_length_ptr51, align 4
  %list_store_id53 = fptoui double %list_id_f6449 to i32
  %list_value_ptr54 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id53, i32 %list_len52
  %list_tag_ptr55 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id53, i32 %list_len52
  store double %pop_val43, ptr %list_value_ptr54, align 8
  store i32 %pop_tag45, ptr %list_tag_ptr55, align 4
  %list_len_inc56 = add i32 %list_len52, 1
  store i32 %list_len_inc56, ptr %list_length_ptr51, align 4
  %append_list_id57 = fptoui double %list_id_f6449 to i32
  %list_length_ptr58 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id57
  %list_len59 = load i32, ptr %list_length_ptr58, align 4
  %list_store_id60 = fptoui double %list_id_f6449 to i32
  %list_value_ptr61 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id60, i32 %list_len59
  %list_tag_ptr62 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id60, i32 %list_len59
  store double %pop_val37, ptr %list_value_ptr61, align 8
  store i32 %pop_tag39, ptr %list_tag_ptr62, align 4
  %list_len_inc63 = add i32 %list_len59, 1
  store i32 %list_len_inc63, ptr %list_length_ptr58, align 4
  %sp64 = load i32, ptr %sp, align 4
  %push_slot65 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp64
  store double %list_id_f6449, ptr %push_slot65, align 8
  %push_tag_slot66 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp64
  store i32 5, ptr %push_tag_slot66, align 4
  %sp_inc67 = add i32 %sp64, 1
  store i32 %sp_inc67, ptr %sp, align 4
  %sp68 = load i32, ptr %sp, align 4
  %push_slot69 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp68
  store double 5.000000e+00, ptr %push_slot69, align 8
  %push_tag_slot70 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp68
  store i32 0, ptr %push_tag_slot70, align 4
  %sp_inc71 = add i32 %sp68, 1
  store i32 %sp_inc71, ptr %sp, align 4
  %sp72 = load i32, ptr %sp, align 4
  %push_slot73 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp72
  store double 6.000000e+00, ptr %push_slot73, align 8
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
  %sp82 = load i32, ptr %sp, align 4
  %sp_dec83 = sub i32 %sp82, 1
  store i32 %sp_dec83, ptr %sp, align 4
  %pop_slot84 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec83
  %pop_val85 = load double, ptr %pop_slot84, align 8
  %pop_tag_slot86 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec83
  %pop_tag87 = load i32, ptr %pop_tag_slot86, align 4
  %list_id88 = load i32, ptr %next_list_id, align 4
  %next_list_id89 = add i32 %list_id88, 1
  store i32 %next_list_id89, ptr %next_list_id, align 4
  %list_length_ptr90 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_id88
  store i32 0, ptr %list_length_ptr90, align 4
  %list_id_f6491 = uitofp i32 %list_id88 to double
  %append_list_id92 = fptoui double %list_id_f6491 to i32
  %list_length_ptr93 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id92
  %list_len94 = load i32, ptr %list_length_ptr93, align 4
  %list_store_id95 = fptoui double %list_id_f6491 to i32
  %list_value_ptr96 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id95, i32 %list_len94
  %list_tag_ptr97 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id95, i32 %list_len94
  store double %pop_val85, ptr %list_value_ptr96, align 8
  store i32 %pop_tag87, ptr %list_tag_ptr97, align 4
  %list_len_inc98 = add i32 %list_len94, 1
  store i32 %list_len_inc98, ptr %list_length_ptr93, align 4
  %append_list_id99 = fptoui double %list_id_f6491 to i32
  %list_length_ptr100 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id99
  %list_len101 = load i32, ptr %list_length_ptr100, align 4
  %list_store_id102 = fptoui double %list_id_f6491 to i32
  %list_value_ptr103 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id102, i32 %list_len101
  %list_tag_ptr104 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id102, i32 %list_len101
  store double %pop_val79, ptr %list_value_ptr103, align 8
  store i32 %pop_tag81, ptr %list_tag_ptr104, align 4
  %list_len_inc105 = add i32 %list_len101, 1
  store i32 %list_len_inc105, ptr %list_length_ptr100, align 4
  %sp106 = load i32, ptr %sp, align 4
  %push_slot107 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp106
  store double %list_id_f6491, ptr %push_slot107, align 8
  %push_tag_slot108 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp106
  store i32 5, ptr %push_tag_slot108, align 4
  %sp_inc109 = add i32 %sp106, 1
  store i32 %sp_inc109, ptr %sp, align 4
  %sp110 = load i32, ptr %sp, align 4
  %sp_dec111 = sub i32 %sp110, 1
  store i32 %sp_dec111, ptr %sp, align 4
  %pop_slot112 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec111
  %pop_val113 = load double, ptr %pop_slot112, align 8
  %pop_tag_slot114 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec111
  %pop_tag115 = load i32, ptr %pop_tag_slot114, align 4
  %sp116 = load i32, ptr %sp, align 4
  %sp_dec117 = sub i32 %sp116, 1
  store i32 %sp_dec117, ptr %sp, align 4
  %pop_slot118 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec117
  %pop_val119 = load double, ptr %pop_slot118, align 8
  %pop_tag_slot120 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec117
  %pop_tag121 = load i32, ptr %pop_tag_slot120, align 4
  %sp122 = load i32, ptr %sp, align 4
  %sp_dec123 = sub i32 %sp122, 1
  store i32 %sp_dec123, ptr %sp, align 4
  %pop_slot124 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec123
  %pop_val125 = load double, ptr %pop_slot124, align 8
  %pop_tag_slot126 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec123
  %pop_tag127 = load i32, ptr %pop_tag_slot126, align 4
  %list_id128 = load i32, ptr %next_list_id, align 4
  %next_list_id129 = add i32 %list_id128, 1
  store i32 %next_list_id129, ptr %next_list_id, align 4
  %list_length_ptr130 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_id128
  store i32 0, ptr %list_length_ptr130, align 4
  %list_id_f64131 = uitofp i32 %list_id128 to double
  %append_list_id132 = fptoui double %list_id_f64131 to i32
  %list_length_ptr133 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id132
  %list_len134 = load i32, ptr %list_length_ptr133, align 4
  %list_store_id135 = fptoui double %list_id_f64131 to i32
  %list_value_ptr136 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id135, i32 %list_len134
  %list_tag_ptr137 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id135, i32 %list_len134
  store double %pop_val125, ptr %list_value_ptr136, align 8
  store i32 %pop_tag127, ptr %list_tag_ptr137, align 4
  %list_len_inc138 = add i32 %list_len134, 1
  store i32 %list_len_inc138, ptr %list_length_ptr133, align 4
  %append_list_id139 = fptoui double %list_id_f64131 to i32
  %list_length_ptr140 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id139
  %list_len141 = load i32, ptr %list_length_ptr140, align 4
  %list_store_id142 = fptoui double %list_id_f64131 to i32
  %list_value_ptr143 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id142, i32 %list_len141
  %list_tag_ptr144 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id142, i32 %list_len141
  store double %pop_val119, ptr %list_value_ptr143, align 8
  store i32 %pop_tag121, ptr %list_tag_ptr144, align 4
  %list_len_inc145 = add i32 %list_len141, 1
  store i32 %list_len_inc145, ptr %list_length_ptr140, align 4
  %append_list_id146 = fptoui double %list_id_f64131 to i32
  %list_length_ptr147 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id146
  %list_len148 = load i32, ptr %list_length_ptr147, align 4
  %list_store_id149 = fptoui double %list_id_f64131 to i32
  %list_value_ptr150 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id149, i32 %list_len148
  %list_tag_ptr151 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id149, i32 %list_len148
  store double %pop_val113, ptr %list_value_ptr150, align 8
  store i32 %pop_tag115, ptr %list_tag_ptr151, align 4
  %list_len_inc152 = add i32 %list_len148, 1
  store i32 %list_len_inc152, ptr %list_length_ptr147, align 4
  %sp153 = load i32, ptr %sp, align 4
  %push_slot154 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp153
  store double %list_id_f64131, ptr %push_slot154, align 8
  %push_tag_slot155 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp153
  store i32 5, ptr %push_tag_slot155, align 4
  %sp_inc156 = add i32 %sp153, 1
  store i32 %sp_inc156, ptr %sp, align 4
  %sp157 = load i32, ptr %sp, align 4
  %sp_dec158 = sub i32 %sp157, 1
  store i32 %sp_dec158, ptr %sp, align 4
  %pop_slot159 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec158
  %pop_val160 = load double, ptr %pop_slot159, align 8
  %pop_tag_slot161 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec158
  %pop_tag162 = load i32, ptr %pop_tag_slot161, align 4
  store double %pop_val160, ptr %grid_ptr, align 8
  store i32 %pop_tag162, ptr %grid_tag_ptr, align 4
  %load_var = load double, ptr %grid_ptr, align 8
  %load_tag = load i32, ptr %grid_tag_ptr, align 4
  %sp163 = load i32, ptr %sp, align 4
  %push_slot164 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp163
  store double %load_var, ptr %push_slot164, align 8
  %push_tag_slot165 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp163
  store i32 %load_tag, ptr %push_tag_slot165, align 4
  %sp_inc166 = add i32 %sp163, 1
  store i32 %sp_inc166, ptr %sp, align 4
  %sp167 = load i32, ptr %sp, align 4
  %push_slot168 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp167
  store double 0.000000e+00, ptr %push_slot168, align 8
  %push_tag_slot169 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp167
  store i32 0, ptr %push_tag_slot169, align 4
  %sp_inc170 = add i32 %sp167, 1
  store i32 %sp_inc170, ptr %sp, align 4
  %sp171 = load i32, ptr %sp, align 4
  %sp_dec172 = sub i32 %sp171, 1
  store i32 %sp_dec172, ptr %sp, align 4
  %pop_slot173 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec172
  %pop_val174 = load double, ptr %pop_slot173, align 8
  %pop_tag_slot175 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec172
  %pop_tag176 = load i32, ptr %pop_tag_slot175, align 4
  %sp177 = load i32, ptr %sp, align 4
  %sp_dec178 = sub i32 %sp177, 1
  store i32 %sp_dec178, ptr %sp, align 4
  %pop_slot179 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec178
  %pop_val180 = load double, ptr %pop_slot179, align 8
  %pop_tag_slot181 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec178
  %pop_tag182 = load i32, ptr %pop_tag_slot181, align 4
  %subscr_index = fptoui double %pop_val174 to i32
  %list_load_id = fptoui double %pop_val180 to i32
  %list_value_ptr183 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id, i32 %subscr_index
  %list_tag_ptr184 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id, i32 %subscr_index
  %list_value = load double, ptr %list_value_ptr183, align 8
  %list_tag = load i32, ptr %list_tag_ptr184, align 4
  %sp185 = load i32, ptr %sp, align 4
  %push_slot186 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp185
  store double %list_value, ptr %push_slot186, align 8
  %push_tag_slot187 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp185
  store i32 %list_tag, ptr %push_tag_slot187, align 4
  %sp_inc188 = add i32 %sp185, 1
  store i32 %sp_inc188, ptr %sp, align 4
  %sp189 = load i32, ptr %sp, align 4
  %push_slot190 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp189
  store double 1.000000e+00, ptr %push_slot190, align 8
  %push_tag_slot191 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp189
  store i32 0, ptr %push_tag_slot191, align 4
  %sp_inc192 = add i32 %sp189, 1
  store i32 %sp_inc192, ptr %sp, align 4
  %sp193 = load i32, ptr %sp, align 4
  %sp_dec194 = sub i32 %sp193, 1
  store i32 %sp_dec194, ptr %sp, align 4
  %pop_slot195 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec194
  %pop_val196 = load double, ptr %pop_slot195, align 8
  %pop_tag_slot197 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec194
  %pop_tag198 = load i32, ptr %pop_tag_slot197, align 4
  %sp199 = load i32, ptr %sp, align 4
  %sp_dec200 = sub i32 %sp199, 1
  store i32 %sp_dec200, ptr %sp, align 4
  %pop_slot201 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec200
  %pop_val202 = load double, ptr %pop_slot201, align 8
  %pop_tag_slot203 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec200
  %pop_tag204 = load i32, ptr %pop_tag_slot203, align 4
  %subscr_index205 = fptoui double %pop_val196 to i32
  %list_load_id206 = fptoui double %pop_val202 to i32
  %list_value_ptr207 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id206, i32 %subscr_index205
  %list_tag_ptr208 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id206, i32 %subscr_index205
  %list_value209 = load double, ptr %list_value_ptr207, align 8
  %list_tag210 = load i32, ptr %list_tag_ptr208, align 4
  %sp211 = load i32, ptr %sp, align 4
  %push_slot212 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp211
  store double %list_value209, ptr %push_slot212, align 8
  %push_tag_slot213 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp211
  store i32 %list_tag210, ptr %push_tag_slot213, align 4
  %sp_inc214 = add i32 %sp211, 1
  store i32 %sp_inc214, ptr %sp, align 4
  %sp215 = load i32, ptr %sp, align 4
  %sp_dec216 = sub i32 %sp215, 1
  store i32 %sp_dec216, ptr %sp, align 4
  %pop_slot217 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec216
  %pop_val218 = load double, ptr %pop_slot217, align 8
  %pop_tag_slot219 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec216
  %pop_tag220 = load i32, ptr %pop_tag_slot219, align 4
  %is_bool = icmp eq i32 %pop_tag220, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

b88:                                              ; preds = %b92, %print_after307
  %sp388 = load i32, ptr %sp, align 4
  %sp_dec389 = sub i32 %sp388, 1
  store i32 %sp_dec389, ptr %sp, align 4
  %pop_slot390 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec389
  %pop_val391 = load double, ptr %pop_slot390, align 8
  %pop_tag_slot392 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec389
  %pop_tag393 = load i32, ptr %pop_tag_slot392, align 4
  %iter_current = load double, ptr %iter88_current, align 8
  %iter_end = load double, ptr %iter88_end, align 8
  %iter_has_next = fcmp olt double %iter_current, %iter_end
  br i1 %iter_has_next, label %for88_yield, label %b148

b92:                                              ; preds = %iter_yield_after
  %sp407 = load i32, ptr %sp, align 4
  %sp_dec408 = sub i32 %sp407, 1
  store i32 %sp_dec408, ptr %sp, align 4
  %pop_slot409 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec408
  %pop_val410 = load double, ptr %pop_slot409, align 8
  %pop_tag_slot411 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec408
  %pop_tag412 = load i32, ptr %pop_tag_slot411, align 4
  store double %pop_val410, ptr %row_ptr, align 8
  store i32 %pop_tag412, ptr %row_tag_ptr, align 4
  %load_var413 = load double, ptr %row_sums_ptr, align 8
  %load_tag414 = load i32, ptr %row_sums_tag_ptr, align 4
  %sp415 = load i32, ptr %sp, align 4
  %push_slot416 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp415
  store double %load_var413, ptr %push_slot416, align 8
  %push_tag_slot417 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp415
  store i32 %load_tag414, ptr %push_tag_slot417, align 4
  %sp_inc418 = add i32 %sp415, 1
  store i32 %sp_inc418, ptr %sp, align 4
  %sp419 = load i32, ptr %sp, align 4
  %sp_dec420 = sub i32 %sp419, 1
  store i32 %sp_dec420, ptr %sp, align 4
  %pop_slot421 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec420
  %pop_val422 = load double, ptr %pop_slot421, align 8
  %pop_tag_slot423 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec420
  %pop_tag424 = load i32, ptr %pop_tag_slot423, align 4
  %sp425 = load i32, ptr %sp, align 4
  %push_slot426 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp425
  store double %pop_val422, ptr %push_slot426, align 8
  %push_tag_slot427 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp425
  store i32 %pop_tag424, ptr %push_tag_slot427, align 4
  %sp_inc428 = add i32 %sp425, 1
  store i32 %sp_inc428, ptr %sp, align 4
  %load_var429 = load double, ptr %row_ptr, align 8
  %load_tag430 = load i32, ptr %row_tag_ptr, align 4
  %sp431 = load i32, ptr %sp, align 4
  %push_slot432 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp431
  store double %load_var429, ptr %push_slot432, align 8
  %push_tag_slot433 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp431
  store i32 %load_tag430, ptr %push_tag_slot433, align 4
  %sp_inc434 = add i32 %sp431, 1
  store i32 %sp_inc434, ptr %sp, align 4
  %sp435 = load i32, ptr %sp, align 4
  %push_slot436 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp435
  store double 0.000000e+00, ptr %push_slot436, align 8
  %push_tag_slot437 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp435
  store i32 0, ptr %push_tag_slot437, align 4
  %sp_inc438 = add i32 %sp435, 1
  store i32 %sp_inc438, ptr %sp, align 4
  %sp439 = load i32, ptr %sp, align 4
  %sp_dec440 = sub i32 %sp439, 1
  store i32 %sp_dec440, ptr %sp, align 4
  %pop_slot441 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec440
  %pop_val442 = load double, ptr %pop_slot441, align 8
  %pop_tag_slot443 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec440
  %pop_tag444 = load i32, ptr %pop_tag_slot443, align 4
  %sp445 = load i32, ptr %sp, align 4
  %sp_dec446 = sub i32 %sp445, 1
  store i32 %sp_dec446, ptr %sp, align 4
  %pop_slot447 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec446
  %pop_val448 = load double, ptr %pop_slot447, align 8
  %pop_tag_slot449 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec446
  %pop_tag450 = load i32, ptr %pop_tag_slot449, align 4
  %subscr_index451 = fptoui double %pop_val442 to i32
  %list_load_id452 = fptoui double %pop_val448 to i32
  %list_value_ptr453 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id452, i32 %subscr_index451
  %list_tag_ptr454 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id452, i32 %subscr_index451
  %list_value455 = load double, ptr %list_value_ptr453, align 8
  %list_tag456 = load i32, ptr %list_tag_ptr454, align 4
  %sp457 = load i32, ptr %sp, align 4
  %push_slot458 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp457
  store double %list_value455, ptr %push_slot458, align 8
  %push_tag_slot459 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp457
  store i32 %list_tag456, ptr %push_tag_slot459, align 4
  %sp_inc460 = add i32 %sp457, 1
  store i32 %sp_inc460, ptr %sp, align 4
  %load_var461 = load double, ptr %row_ptr, align 8
  %load_tag462 = load i32, ptr %row_tag_ptr, align 4
  %sp463 = load i32, ptr %sp, align 4
  %push_slot464 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp463
  store double %load_var461, ptr %push_slot464, align 8
  %push_tag_slot465 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp463
  store i32 %load_tag462, ptr %push_tag_slot465, align 4
  %sp_inc466 = add i32 %sp463, 1
  store i32 %sp_inc466, ptr %sp, align 4
  %sp467 = load i32, ptr %sp, align 4
  %push_slot468 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp467
  store double 1.000000e+00, ptr %push_slot468, align 8
  %push_tag_slot469 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp467
  store i32 0, ptr %push_tag_slot469, align 4
  %sp_inc470 = add i32 %sp467, 1
  store i32 %sp_inc470, ptr %sp, align 4
  %sp471 = load i32, ptr %sp, align 4
  %sp_dec472 = sub i32 %sp471, 1
  store i32 %sp_dec472, ptr %sp, align 4
  %pop_slot473 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec472
  %pop_val474 = load double, ptr %pop_slot473, align 8
  %pop_tag_slot475 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec472
  %pop_tag476 = load i32, ptr %pop_tag_slot475, align 4
  %sp477 = load i32, ptr %sp, align 4
  %sp_dec478 = sub i32 %sp477, 1
  store i32 %sp_dec478, ptr %sp, align 4
  %pop_slot479 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec478
  %pop_val480 = load double, ptr %pop_slot479, align 8
  %pop_tag_slot481 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec478
  %pop_tag482 = load i32, ptr %pop_tag_slot481, align 4
  %subscr_index483 = fptoui double %pop_val474 to i32
  %list_load_id484 = fptoui double %pop_val480 to i32
  %list_value_ptr485 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id484, i32 %subscr_index483
  %list_tag_ptr486 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id484, i32 %subscr_index483
  %list_value487 = load double, ptr %list_value_ptr485, align 8
  %list_tag488 = load i32, ptr %list_tag_ptr486, align 4
  %sp489 = load i32, ptr %sp, align 4
  %push_slot490 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp489
  store double %list_value487, ptr %push_slot490, align 8
  %push_tag_slot491 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp489
  store i32 %list_tag488, ptr %push_tag_slot491, align 4
  %sp_inc492 = add i32 %sp489, 1
  store i32 %sp_inc492, ptr %sp, align 4
  %sp493 = load i32, ptr %sp, align 4
  %sp_dec494 = sub i32 %sp493, 1
  store i32 %sp_dec494, ptr %sp, align 4
  %pop_slot495 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec494
  %pop_val496 = load double, ptr %pop_slot495, align 8
  %pop_tag_slot497 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec494
  %pop_tag498 = load i32, ptr %pop_tag_slot497, align 4
  %sp499 = load i32, ptr %sp, align 4
  %sp_dec500 = sub i32 %sp499, 1
  store i32 %sp_dec500, ptr %sp, align 4
  %pop_slot501 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec500
  %pop_val502 = load double, ptr %pop_slot501, align 8
  %pop_tag_slot503 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec500
  %pop_tag504 = load i32, ptr %pop_tag_slot503, align 4
  %fadd = fadd double %pop_val502, %pop_val496
  %sp505 = load i32, ptr %sp, align 4
  %push_slot506 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp505
  store double %fadd, ptr %push_slot506, align 8
  %push_tag_slot507 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp505
  store i32 0, ptr %push_tag_slot507, align 4
  %sp_inc508 = add i32 %sp505, 1
  store i32 %sp_inc508, ptr %sp, align 4
  %sp509 = load i32, ptr %sp, align 4
  %sp_dec510 = sub i32 %sp509, 1
  store i32 %sp_dec510, ptr %sp, align 4
  %pop_slot511 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec510
  %pop_val512 = load double, ptr %pop_slot511, align 8
  %pop_tag_slot513 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec510
  %pop_tag514 = load i32, ptr %pop_tag_slot513, align 4
  %sp515 = load i32, ptr %sp, align 4
  %sp_dec516 = sub i32 %sp515, 1
  store i32 %sp_dec516, ptr %sp, align 4
  %pop_slot517 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec516
  %pop_val518 = load double, ptr %pop_slot517, align 8
  %pop_tag_slot519 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec516
  %pop_tag520 = load i32, ptr %pop_tag_slot519, align 4
  %append_list_id521 = fptoui double %pop_val518 to i32
  %list_length_ptr522 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id521
  %list_len523 = load i32, ptr %list_length_ptr522, align 4
  %list_store_id524 = fptoui double %pop_val518 to i32
  %list_value_ptr525 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_store_id524, i32 %list_len523
  %list_tag_ptr526 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_store_id524, i32 %list_len523
  store double %pop_val512, ptr %list_value_ptr525, align 8
  store i32 %pop_tag514, ptr %list_tag_ptr526, align 4
  %list_len_inc527 = add i32 %list_len523, 1
  store i32 %list_len_inc527, ptr %list_length_ptr522, align 4
  %sp528 = load i32, ptr %sp, align 4
  %push_slot529 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp528
  store double 0.000000e+00, ptr %push_slot529, align 8
  %push_tag_slot530 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp528
  store i32 0, ptr %push_tag_slot530, align 4
  %sp_inc531 = add i32 %sp528, 1
  store i32 %sp_inc531, ptr %sp, align 4
  %sp532 = load i32, ptr %sp, align 4
  %sp_dec533 = sub i32 %sp532, 1
  store i32 %sp_dec533, ptr %sp, align 4
  %pop_slot534 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec533
  %pop_val535 = load double, ptr %pop_slot534, align 8
  %pop_tag_slot536 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec533
  %pop_tag537 = load i32, ptr %pop_tag_slot536, align 4
  br label %b88

b148:                                             ; preds = %b88
  %load_var538 = load double, ptr %row_sums_ptr, align 8
  %load_tag539 = load i32, ptr %row_sums_tag_ptr, align 4
  %sp540 = load i32, ptr %sp, align 4
  %push_slot541 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp540
  store double %load_var538, ptr %push_slot541, align 8
  %push_tag_slot542 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp540
  store i32 %load_tag539, ptr %push_tag_slot542, align 4
  %sp_inc543 = add i32 %sp540, 1
  store i32 %sp_inc543, ptr %sp, align 4
  %sp544 = load i32, ptr %sp, align 4
  %sp_dec545 = sub i32 %sp544, 1
  store i32 %sp_dec545, ptr %sp, align 4
  %pop_slot546 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec545
  %pop_val547 = load double, ptr %pop_slot546, align 8
  %pop_tag_slot548 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec545
  %pop_tag549 = load i32, ptr %pop_tag_slot548, align 4
  %iter154_current = alloca double, align 8
  %iter154_end = alloca double, align 8
  store double 0.000000e+00, ptr %iter154_current, align 8
  %list_len_id550 = fptoui double %pop_val547 to i32
  %list_length_ptr551 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id550
  %list_len552 = load i32, ptr %list_length_ptr551, align 4
  %list_iter_len_f64553 = uitofp i32 %list_len552 to double
  %iterable_is_list554 = icmp eq i32 %pop_tag549, 5
  %iter_end_value555 = select i1 %iterable_is_list554, double %list_iter_len_f64553, double %pop_val547
  store double %iter_end_value555, ptr %iter154_end, align 8
  %sp556 = load i32, ptr %sp, align 4
  %push_slot557 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp556
  store double %pop_val547, ptr %push_slot557, align 8
  %push_tag_slot558 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp556
  store i32 %pop_tag549, ptr %push_tag_slot558, align 4
  %sp_inc559 = add i32 %sp556, 1
  store i32 %sp_inc559, ptr %sp, align 4
  br label %b154

b154:                                             ; preds = %print_after614, %b148
  %sp560 = load i32, ptr %sp, align 4
  %sp_dec561 = sub i32 %sp560, 1
  store i32 %sp_dec561, ptr %sp, align 4
  %pop_slot562 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec561
  %pop_val563 = load double, ptr %pop_slot562, align 8
  %pop_tag_slot564 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec561
  %pop_tag565 = load i32, ptr %pop_tag_slot564, align 4
  %iter_current566 = load double, ptr %iter154_current, align 8
  %iter_end567 = load double, ptr %iter154_end, align 8
  %iter_has_next568 = fcmp olt double %iter_current566, %iter_end567
  br i1 %iter_has_next568, label %for154_yield, label %b178

b158:                                             ; preds = %iter_yield_after576
  %sp592 = load i32, ptr %sp, align 4
  %sp_dec593 = sub i32 %sp592, 1
  store i32 %sp_dec593, ptr %sp, align 4
  %pop_slot594 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec593
  %pop_val595 = load double, ptr %pop_slot594, align 8
  %pop_tag_slot596 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec593
  %pop_tag597 = load i32, ptr %pop_tag_slot596, align 4
  store double %pop_val595, ptr %s_ptr, align 8
  store i32 %pop_tag597, ptr %s_tag_ptr, align 4
  %load_var598 = load double, ptr %s_ptr, align 8
  %load_tag599 = load i32, ptr %s_tag_ptr, align 4
  %sp600 = load i32, ptr %sp, align 4
  %push_slot601 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp600
  store double %load_var598, ptr %push_slot601, align 8
  %push_tag_slot602 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp600
  store i32 %load_tag599, ptr %push_tag_slot602, align 4
  %sp_inc603 = add i32 %sp600, 1
  store i32 %sp_inc603, ptr %sp, align 4
  %sp604 = load i32, ptr %sp, align 4
  %sp_dec605 = sub i32 %sp604, 1
  store i32 %sp_dec605, ptr %sp, align 4
  %pop_slot606 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec605
  %pop_val607 = load double, ptr %pop_slot606, align 8
  %pop_tag_slot608 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec605
  %pop_tag609 = load i32, ptr %pop_tag_slot608, align 4
  %is_bool615 = icmp eq i32 %pop_tag609, 1
  br i1 %is_bool615, label %print_bool610, label %print_dispatch_non_bool616

b178:                                             ; preds = %b154
  ret double 0.000000e+00

print_bool:                                       ; preds = %b0
  %bool_true = fcmp one double %pop_val218, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_list
  %string_id = fptoui double %pop_val218 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id = fptoui double %pop_val218 to i32
  %list_length_ptr221 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len222 = load i32, ptr %list_length_ptr221, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_number:                                     ; preds = %print_dispatch_non_list
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val218)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_list_after, %print_string_default, %print_false, %print_true
  %sp229 = load i32, ptr %sp, align 4
  %push_slot230 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp229
  store double 0.000000e+00, ptr %push_slot230, align 8
  %push_tag_slot231 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp229
  store i32 0, ptr %push_tag_slot231, align 4
  %sp_inc232 = add i32 %sp229, 1
  store i32 %sp_inc232, ptr %sp, align 4
  %sp233 = load i32, ptr %sp, align 4
  %sp_dec234 = sub i32 %sp233, 1
  store i32 %sp_dec234, ptr %sp, align 4
  %pop_slot235 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec234
  %pop_val236 = load double, ptr %pop_slot235, align 8
  %pop_tag_slot237 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec234
  %pop_tag238 = load i32, ptr %pop_tag_slot237, align 4
  %load_var239 = load double, ptr %grid_ptr, align 8
  %load_tag240 = load i32, ptr %grid_tag_ptr, align 4
  %sp241 = load i32, ptr %sp, align 4
  %push_slot242 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp241
  store double %load_var239, ptr %push_slot242, align 8
  %push_tag_slot243 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp241
  store i32 %load_tag240, ptr %push_tag_slot243, align 4
  %sp_inc244 = add i32 %sp241, 1
  store i32 %sp_inc244, ptr %sp, align 4
  %sp245 = load i32, ptr %sp, align 4
  %push_slot246 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp245
  store double 2.000000e+00, ptr %push_slot246, align 8
  %push_tag_slot247 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp245
  store i32 0, ptr %push_tag_slot247, align 4
  %sp_inc248 = add i32 %sp245, 1
  store i32 %sp_inc248, ptr %sp, align 4
  %sp249 = load i32, ptr %sp, align 4
  %sp_dec250 = sub i32 %sp249, 1
  store i32 %sp_dec250, ptr %sp, align 4
  %pop_slot251 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec250
  %pop_val252 = load double, ptr %pop_slot251, align 8
  %pop_tag_slot253 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec250
  %pop_tag254 = load i32, ptr %pop_tag_slot253, align 4
  %sp255 = load i32, ptr %sp, align 4
  %sp_dec256 = sub i32 %sp255, 1
  store i32 %sp_dec256, ptr %sp, align 4
  %pop_slot257 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec256
  %pop_val258 = load double, ptr %pop_slot257, align 8
  %pop_tag_slot259 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec256
  %pop_tag260 = load i32, ptr %pop_tag_slot259, align 4
  %subscr_index261 = fptoui double %pop_val252 to i32
  %list_load_id262 = fptoui double %pop_val258 to i32
  %list_value_ptr263 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id262, i32 %subscr_index261
  %list_tag_ptr264 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id262, i32 %subscr_index261
  %list_value265 = load double, ptr %list_value_ptr263, align 8
  %list_tag266 = load i32, ptr %list_tag_ptr264, align 4
  %sp267 = load i32, ptr %sp, align 4
  %push_slot268 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp267
  store double %list_value265, ptr %push_slot268, align 8
  %push_tag_slot269 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp267
  store i32 %list_tag266, ptr %push_tag_slot269, align 4
  %sp_inc270 = add i32 %sp267, 1
  store i32 %sp_inc270, ptr %sp, align 4
  %sp271 = load i32, ptr %sp, align 4
  %push_slot272 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp271
  store double 0.000000e+00, ptr %push_slot272, align 8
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
  %subscr_index287 = fptoui double %pop_val278 to i32
  %list_load_id288 = fptoui double %pop_val284 to i32
  %list_value_ptr289 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id288, i32 %subscr_index287
  %list_tag_ptr290 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id288, i32 %subscr_index287
  %list_value291 = load double, ptr %list_value_ptr289, align 8
  %list_tag292 = load i32, ptr %list_tag_ptr290, align 4
  %sp293 = load i32, ptr %sp, align 4
  %push_slot294 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp293
  store double %list_value291, ptr %push_slot294, align 8
  %push_tag_slot295 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp293
  store i32 %list_tag292, ptr %push_tag_slot295, align 4
  %sp_inc296 = add i32 %sp293, 1
  store i32 %sp_inc296, ptr %sp, align 4
  %sp297 = load i32, ptr %sp, align 4
  %sp_dec298 = sub i32 %sp297, 1
  store i32 %sp_dec298, ptr %sp, align 4
  %pop_slot299 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec298
  %pop_val300 = load double, ptr %pop_slot299, align 8
  %pop_tag_slot301 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec298
  %pop_tag302 = load i32, ptr %pop_tag_slot301, align 4
  %is_bool308 = icmp eq i32 %pop_tag302, 1
  br i1 %is_bool308, label %print_bool303, label %print_dispatch_non_bool309

print_dispatch_non_bool:                          ; preds = %b0
  %is_list = icmp eq i32 %pop_tag220, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_string = icmp eq i32 %pop_tag220, 4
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
  %print_list_keep_going = icmp ult i32 %print_list_index, %list_len222
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after

print_list_body:                                  ; preds = %print_list_cond
  %print_list_index223 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index223, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id224 = fptoui double %pop_val218 to i32
  %list_value_ptr225 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id224, i32 %print_list_index223
  %list_tag_ptr226 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id224, i32 %print_list_index223
  %list_value227 = load double, ptr %list_value_ptr225, align 8
  %list_tag228 = load i32, ptr %list_tag_ptr226, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline, double %list_value227)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond

print_bool303:                                    ; preds = %print_after
  %bool_true313 = fcmp one double %pop_val300, 0.000000e+00
  br i1 %bool_true313, label %print_true314, label %print_false315

print_string304:                                  ; preds = %print_dispatch_non_list311
  %string_id318 = fptoui double %pop_val300 to i32
  switch i32 %string_id318, label %print_string_default319 [
  ]

print_list305:                                    ; preds = %print_dispatch_non_bool309
  %print_list_open320 = call i32 (ptr, ...) @printf(ptr @list_open.3)
  %list_len_id321 = fptoui double %pop_val300 to i32
  %list_length_ptr322 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id321
  %list_len323 = load i32, ptr %list_length_ptr322, align 4
  %print_list_i324 = alloca i32, align 4
  store i32 0, ptr %print_list_i324, align 4
  br label %print_list_cond325

print_number306:                                  ; preds = %print_dispatch_non_list311
  %print_number_call344 = call i32 (ptr, ...) @printf(ptr @fmt_print.7, double %pop_val300)
  br label %print_after307

print_after307:                                   ; preds = %print_number306, %print_list_after327, %print_string_default319, %print_false315, %print_true314
  %sp345 = load i32, ptr %sp, align 4
  %push_slot346 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp345
  store double 0.000000e+00, ptr %push_slot346, align 8
  %push_tag_slot347 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp345
  store i32 0, ptr %push_tag_slot347, align 4
  %sp_inc348 = add i32 %sp345, 1
  store i32 %sp_inc348, ptr %sp, align 4
  %sp349 = load i32, ptr %sp, align 4
  %sp_dec350 = sub i32 %sp349, 1
  store i32 %sp_dec350, ptr %sp, align 4
  %pop_slot351 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec350
  %pop_val352 = load double, ptr %pop_slot351, align 8
  %pop_tag_slot353 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec350
  %pop_tag354 = load i32, ptr %pop_tag_slot353, align 4
  %list_id355 = load i32, ptr %next_list_id, align 4
  %next_list_id356 = add i32 %list_id355, 1
  store i32 %next_list_id356, ptr %next_list_id, align 4
  %list_length_ptr357 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_id355
  store i32 0, ptr %list_length_ptr357, align 4
  %list_id_f64358 = uitofp i32 %list_id355 to double
  %sp359 = load i32, ptr %sp, align 4
  %push_slot360 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp359
  store double %list_id_f64358, ptr %push_slot360, align 8
  %push_tag_slot361 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp359
  store i32 5, ptr %push_tag_slot361, align 4
  %sp_inc362 = add i32 %sp359, 1
  store i32 %sp_inc362, ptr %sp, align 4
  %sp363 = load i32, ptr %sp, align 4
  %sp_dec364 = sub i32 %sp363, 1
  store i32 %sp_dec364, ptr %sp, align 4
  %pop_slot365 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec364
  %pop_val366 = load double, ptr %pop_slot365, align 8
  %pop_tag_slot367 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec364
  %pop_tag368 = load i32, ptr %pop_tag_slot367, align 4
  store double %pop_val366, ptr %row_sums_ptr, align 8
  store i32 %pop_tag368, ptr %row_sums_tag_ptr, align 4
  %load_var369 = load double, ptr %grid_ptr, align 8
  %load_tag370 = load i32, ptr %grid_tag_ptr, align 4
  %sp371 = load i32, ptr %sp, align 4
  %push_slot372 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp371
  store double %load_var369, ptr %push_slot372, align 8
  %push_tag_slot373 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp371
  store i32 %load_tag370, ptr %push_tag_slot373, align 4
  %sp_inc374 = add i32 %sp371, 1
  store i32 %sp_inc374, ptr %sp, align 4
  %sp375 = load i32, ptr %sp, align 4
  %sp_dec376 = sub i32 %sp375, 1
  store i32 %sp_dec376, ptr %sp, align 4
  %pop_slot377 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec376
  %pop_val378 = load double, ptr %pop_slot377, align 8
  %pop_tag_slot379 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec376
  %pop_tag380 = load i32, ptr %pop_tag_slot379, align 4
  %iter88_current = alloca double, align 8
  %iter88_end = alloca double, align 8
  store double 0.000000e+00, ptr %iter88_current, align 8
  %list_len_id381 = fptoui double %pop_val378 to i32
  %list_length_ptr382 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id381
  %list_len383 = load i32, ptr %list_length_ptr382, align 4
  %list_iter_len_f64 = uitofp i32 %list_len383 to double
  %iterable_is_list = icmp eq i32 %pop_tag380, 5
  %iter_end_value = select i1 %iterable_is_list, double %list_iter_len_f64, double %pop_val378
  store double %iter_end_value, ptr %iter88_end, align 8
  %sp384 = load i32, ptr %sp, align 4
  %push_slot385 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp384
  store double %pop_val378, ptr %push_slot385, align 8
  %push_tag_slot386 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp384
  store i32 %pop_tag380, ptr %push_tag_slot386, align 4
  %sp_inc387 = add i32 %sp384, 1
  store i32 %sp_inc387, ptr %sp, align 4
  br label %b88

print_dispatch_non_bool309:                       ; preds = %print_after
  %is_list310 = icmp eq i32 %pop_tag302, 5
  br i1 %is_list310, label %print_list305, label %print_dispatch_non_list311

print_dispatch_non_list311:                       ; preds = %print_dispatch_non_bool309
  %is_string312 = icmp eq i32 %pop_tag302, 4
  br i1 %is_string312, label %print_string304, label %print_number306

print_true314:                                    ; preds = %print_bool303
  %print_true_call316 = call i32 (ptr, ...) @printf(ptr @true_text.1)
  br label %print_after307

print_false315:                                   ; preds = %print_bool303
  %print_false_call317 = call i32 (ptr, ...) @printf(ptr @false_text.2)
  br label %print_after307

print_string_default319:                          ; preds = %print_string304
  br label %print_after307

print_list_cond325:                               ; preds = %print_list_value333, %print_list305
  %print_list_index328 = load i32, ptr %print_list_i324, align 4
  %print_list_keep_going329 = icmp ult i32 %print_list_index328, %list_len323
  br i1 %print_list_keep_going329, label %print_list_body326, label %print_list_after327

print_list_body326:                               ; preds = %print_list_cond325
  %print_list_index330 = load i32, ptr %print_list_i324, align 4
  %print_list_is_first331 = icmp eq i32 %print_list_index330, 0
  br i1 %print_list_is_first331, label %print_list_value333, label %print_list_comma332

print_list_after327:                              ; preds = %print_list_cond325
  %print_list_close343 = call i32 (ptr, ...) @printf(ptr @list_close.6)
  br label %print_after307

print_list_comma332:                              ; preds = %print_list_body326
  %print_list_comma_call334 = call i32 (ptr, ...) @printf(ptr @list_comma.4)
  br label %print_list_value333

print_list_value333:                              ; preds = %print_list_comma332, %print_list_body326
  %list_load_id335 = fptoui double %pop_val300 to i32
  %list_value_ptr336 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id335, i32 %print_list_index330
  %list_tag_ptr337 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id335, i32 %print_list_index330
  %list_value338 = load double, ptr %list_value_ptr336, align 8
  %list_tag339 = load i32, ptr %list_tag_ptr337, align 4
  %print_inline_number_call340 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.5, double %list_value338)
  %print_list_current341 = load i32, ptr %print_list_i324, align 4
  %print_list_next342 = add i32 %print_list_current341, 1
  store i32 %print_list_next342, ptr %print_list_i324, align 4
  br label %print_list_cond325

for88_yield:                                      ; preds = %b88
  %iter_next = fadd double %iter_current, 1.000000e+00
  store double %iter_next, ptr %iter88_current, align 8
  %sp394 = load i32, ptr %sp, align 4
  %push_slot395 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp394
  store double %pop_val391, ptr %push_slot395, align 8
  %push_tag_slot396 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp394
  store i32 %pop_tag393, ptr %push_tag_slot396, align 4
  %sp_inc397 = add i32 %sp394, 1
  store i32 %sp_inc397, ptr %sp, align 4
  %iter_item_value = alloca double, align 8
  %iter_item_tag = alloca i32, align 4
  %iter_marker_is_list = icmp eq i32 %pop_tag393, 5
  br i1 %iter_marker_is_list, label %iter_yield_list, label %iter_yield_range

iter_yield_list:                                  ; preds = %for88_yield
  %list_iter_index = fptoui double %iter_current to i32
  %list_load_id398 = fptoui double %pop_val391 to i32
  %list_value_ptr399 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id398, i32 %list_iter_index
  %list_tag_ptr400 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id398, i32 %list_iter_index
  %list_value401 = load double, ptr %list_value_ptr399, align 8
  %list_tag402 = load i32, ptr %list_tag_ptr400, align 4
  store double %list_value401, ptr %iter_item_value, align 8
  store i32 %list_tag402, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_range:                                 ; preds = %for88_yield
  store double %iter_current, ptr %iter_item_value, align 8
  store i32 0, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_after:                                 ; preds = %iter_yield_range, %iter_yield_list
  %iter_item_value_load = load double, ptr %iter_item_value, align 8
  %iter_item_tag_load = load i32, ptr %iter_item_tag, align 4
  %sp403 = load i32, ptr %sp, align 4
  %push_slot404 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp403
  store double %iter_item_value_load, ptr %push_slot404, align 8
  %push_tag_slot405 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp403
  store i32 %iter_item_tag_load, ptr %push_tag_slot405, align 4
  %sp_inc406 = add i32 %sp403, 1
  store i32 %sp_inc406, ptr %sp, align 4
  br label %b92

for154_yield:                                     ; preds = %b154
  %iter_next569 = fadd double %iter_current566, 1.000000e+00
  store double %iter_next569, ptr %iter154_current, align 8
  %sp570 = load i32, ptr %sp, align 4
  %push_slot571 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp570
  store double %pop_val563, ptr %push_slot571, align 8
  %push_tag_slot572 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp570
  store i32 %pop_tag565, ptr %push_tag_slot572, align 4
  %sp_inc573 = add i32 %sp570, 1
  store i32 %sp_inc573, ptr %sp, align 4
  %iter_item_value577 = alloca double, align 8
  %iter_item_tag578 = alloca i32, align 4
  %iter_marker_is_list579 = icmp eq i32 %pop_tag565, 5
  br i1 %iter_marker_is_list579, label %iter_yield_list574, label %iter_yield_range575

iter_yield_list574:                               ; preds = %for154_yield
  %list_iter_index580 = fptoui double %iter_current566 to i32
  %list_load_id581 = fptoui double %pop_val563 to i32
  %list_value_ptr582 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id581, i32 %list_iter_index580
  %list_tag_ptr583 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id581, i32 %list_iter_index580
  %list_value584 = load double, ptr %list_value_ptr582, align 8
  %list_tag585 = load i32, ptr %list_tag_ptr583, align 4
  store double %list_value584, ptr %iter_item_value577, align 8
  store i32 %list_tag585, ptr %iter_item_tag578, align 4
  br label %iter_yield_after576

iter_yield_range575:                              ; preds = %for154_yield
  store double %iter_current566, ptr %iter_item_value577, align 8
  store i32 0, ptr %iter_item_tag578, align 4
  br label %iter_yield_after576

iter_yield_after576:                              ; preds = %iter_yield_range575, %iter_yield_list574
  %iter_item_value_load586 = load double, ptr %iter_item_value577, align 8
  %iter_item_tag_load587 = load i32, ptr %iter_item_tag578, align 4
  %sp588 = load i32, ptr %sp, align 4
  %push_slot589 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp588
  store double %iter_item_value_load586, ptr %push_slot589, align 8
  %push_tag_slot590 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp588
  store i32 %iter_item_tag_load587, ptr %push_tag_slot590, align 4
  %sp_inc591 = add i32 %sp588, 1
  store i32 %sp_inc591, ptr %sp, align 4
  br label %b158

print_bool610:                                    ; preds = %b158
  %bool_true620 = fcmp one double %pop_val607, 0.000000e+00
  br i1 %bool_true620, label %print_true621, label %print_false622

print_string611:                                  ; preds = %print_dispatch_non_list618
  %string_id625 = fptoui double %pop_val607 to i32
  switch i32 %string_id625, label %print_string_default626 [
  ]

print_list612:                                    ; preds = %print_dispatch_non_bool616
  %print_list_open627 = call i32 (ptr, ...) @printf(ptr @list_open.10)
  %list_len_id628 = fptoui double %pop_val607 to i32
  %list_length_ptr629 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id628
  %list_len630 = load i32, ptr %list_length_ptr629, align 4
  %print_list_i631 = alloca i32, align 4
  store i32 0, ptr %print_list_i631, align 4
  br label %print_list_cond632

print_number613:                                  ; preds = %print_dispatch_non_list618
  %print_number_call651 = call i32 (ptr, ...) @printf(ptr @fmt_print.14, double %pop_val607)
  br label %print_after614

print_after614:                                   ; preds = %print_number613, %print_list_after634, %print_string_default626, %print_false622, %print_true621
  %sp652 = load i32, ptr %sp, align 4
  %push_slot653 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp652
  store double 0.000000e+00, ptr %push_slot653, align 8
  %push_tag_slot654 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp652
  store i32 0, ptr %push_tag_slot654, align 4
  %sp_inc655 = add i32 %sp652, 1
  store i32 %sp_inc655, ptr %sp, align 4
  %sp656 = load i32, ptr %sp, align 4
  %sp_dec657 = sub i32 %sp656, 1
  store i32 %sp_dec657, ptr %sp, align 4
  %pop_slot658 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec657
  %pop_val659 = load double, ptr %pop_slot658, align 8
  %pop_tag_slot660 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec657
  %pop_tag661 = load i32, ptr %pop_tag_slot660, align 4
  br label %b154

print_dispatch_non_bool616:                       ; preds = %b158
  %is_list617 = icmp eq i32 %pop_tag609, 5
  br i1 %is_list617, label %print_list612, label %print_dispatch_non_list618

print_dispatch_non_list618:                       ; preds = %print_dispatch_non_bool616
  %is_string619 = icmp eq i32 %pop_tag609, 4
  br i1 %is_string619, label %print_string611, label %print_number613

print_true621:                                    ; preds = %print_bool610
  %print_true_call623 = call i32 (ptr, ...) @printf(ptr @true_text.8)
  br label %print_after614

print_false622:                                   ; preds = %print_bool610
  %print_false_call624 = call i32 (ptr, ...) @printf(ptr @false_text.9)
  br label %print_after614

print_string_default626:                          ; preds = %print_string611
  br label %print_after614

print_list_cond632:                               ; preds = %print_list_value640, %print_list612
  %print_list_index635 = load i32, ptr %print_list_i631, align 4
  %print_list_keep_going636 = icmp ult i32 %print_list_index635, %list_len630
  br i1 %print_list_keep_going636, label %print_list_body633, label %print_list_after634

print_list_body633:                               ; preds = %print_list_cond632
  %print_list_index637 = load i32, ptr %print_list_i631, align 4
  %print_list_is_first638 = icmp eq i32 %print_list_index637, 0
  br i1 %print_list_is_first638, label %print_list_value640, label %print_list_comma639

print_list_after634:                              ; preds = %print_list_cond632
  %print_list_close650 = call i32 (ptr, ...) @printf(ptr @list_close.13)
  br label %print_after614

print_list_comma639:                              ; preds = %print_list_body633
  %print_list_comma_call641 = call i32 (ptr, ...) @printf(ptr @list_comma.11)
  br label %print_list_value640

print_list_value640:                              ; preds = %print_list_comma639, %print_list_body633
  %list_load_id642 = fptoui double %pop_val607 to i32
  %list_value_ptr643 = getelementptr inbounds [16 x [32 x double]], ptr %list_values, i32 0, i32 %list_load_id642, i32 %print_list_index637
  %list_tag_ptr644 = getelementptr inbounds [16 x [32 x i32]], ptr %list_tags, i32 0, i32 %list_load_id642, i32 %print_list_index637
  %list_value645 = load double, ptr %list_value_ptr643, align 8
  %list_tag646 = load i32, ptr %list_tag_ptr644, align 4
  %print_inline_number_call647 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.12, double %list_value645)
  %print_list_current648 = load i32, ptr %print_list_i631, align 4
  %print_list_next649 = add i32 %print_list_current648, 1
  store i32 %print_list_next649, ptr %print_list_i631, align 4
  br label %print_list_cond632
}

define i32 @main() {
entry:
  %py_main_ret = call double @py_main()
  ret i32 0
}

attributes #0 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
