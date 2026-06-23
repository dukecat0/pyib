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
@true_text.16 = private unnamed_addr constant [6 x i8] c"True\0A\00", align 1
@false_text.17 = private unnamed_addr constant [7 x i8] c"False\0A\00", align 1
@list_open.18 = private unnamed_addr constant [2 x i8] c"[\00", align 1
@list_comma.19 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.20 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@list_close.21 = private unnamed_addr constant [3 x i8] c"]\0A\00", align 1
@dict_open.22 = private unnamed_addr constant [2 x i8] c"{\00", align 1
@dict_comma.23 = private unnamed_addr constant [3 x i8] c", \00", align 1
@fmt_print_inline.24 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_colon.25 = private unnamed_addr constant [3 x i8] c": \00", align 1
@fmt_print_inline.26 = private unnamed_addr constant [6 x i8] c"%.15g\00", align 1
@dict_close.27 = private unnamed_addr constant [3 x i8] c"}\0A\00", align 1
@fmt_print.28 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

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
  %list_capacity_ptr = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %list_id
  store i32 8, ptr %list_capacity_ptr, align 4
  %list_values_alloc = call ptr @malloc(i32 64)
  %list_tags_alloc = call ptr @malloc(i32 32)
  %list_value_base_slot = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_id
  %list_tag_base_slot = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_id
  store ptr %list_values_alloc, ptr %list_value_base_slot, align 8
  store ptr %list_tags_alloc, ptr %list_tag_base_slot, align 8
  %list_id_f64 = uitofp i32 %list_id to double
  %append_list_id = fptoui double %list_id_f64 to i32
  %list_length_ptr14 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id
  %list_len = load i32, ptr %list_length_ptr14, align 4
  %capacity_list_id = fptoui double %list_id_f64 to i32
  %list_capacity_ptr15 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id
  %list_capacity = load i32, ptr %list_capacity_ptr15, align 4
  %list_needs_growth = icmp uge i32 %list_len, %list_capacity
  br i1 %list_needs_growth, label %list_grow, label %list_grow_after

b88:                                              ; preds = %list_grow_after811, %print_after528
  %sp658 = load i32, ptr %sp, align 4
  %sp_dec659 = sub i32 %sp658, 1
  store i32 %sp_dec659, ptr %sp, align 4
  %pop_slot660 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec659
  %pop_val661 = load double, ptr %pop_slot660, align 8
  %pop_tag_slot662 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec659
  %pop_tag663 = load i32, ptr %pop_tag_slot662, align 4
  %iter_current = load double, ptr %iter88_current, align 8
  %iter_end = load double, ptr %iter88_end, align 8
  %iter_has_next = fcmp olt double %iter_current, %iter_end
  br i1 %iter_has_next, label %for88_yield, label %b148

b92:                                              ; preds = %iter_yield_after
  %sp681 = load i32, ptr %sp, align 4
  %sp_dec682 = sub i32 %sp681, 1
  store i32 %sp_dec682, ptr %sp, align 4
  %pop_slot683 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec682
  %pop_val684 = load double, ptr %pop_slot683, align 8
  %pop_tag_slot685 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec682
  %pop_tag686 = load i32, ptr %pop_tag_slot685, align 4
  store double %pop_val684, ptr %row_ptr, align 8
  store i32 %pop_tag686, ptr %row_tag_ptr, align 4
  %load_var687 = load double, ptr %row_sums_ptr, align 8
  %load_tag688 = load i32, ptr %row_sums_tag_ptr, align 4
  %sp689 = load i32, ptr %sp, align 4
  %push_slot690 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp689
  store double %load_var687, ptr %push_slot690, align 8
  %push_tag_slot691 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp689
  store i32 %load_tag688, ptr %push_tag_slot691, align 4
  %sp_inc692 = add i32 %sp689, 1
  store i32 %sp_inc692, ptr %sp, align 4
  %sp693 = load i32, ptr %sp, align 4
  %sp_dec694 = sub i32 %sp693, 1
  store i32 %sp_dec694, ptr %sp, align 4
  %pop_slot695 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec694
  %pop_val696 = load double, ptr %pop_slot695, align 8
  %pop_tag_slot697 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec694
  %pop_tag698 = load i32, ptr %pop_tag_slot697, align 4
  %sp699 = load i32, ptr %sp, align 4
  %push_slot700 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp699
  store double %pop_val696, ptr %push_slot700, align 8
  %push_tag_slot701 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp699
  store i32 %pop_tag698, ptr %push_tag_slot701, align 4
  %sp_inc702 = add i32 %sp699, 1
  store i32 %sp_inc702, ptr %sp, align 4
  %load_var703 = load double, ptr %row_ptr, align 8
  %load_tag704 = load i32, ptr %row_tag_ptr, align 4
  %sp705 = load i32, ptr %sp, align 4
  %push_slot706 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp705
  store double %load_var703, ptr %push_slot706, align 8
  %push_tag_slot707 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp705
  store i32 %load_tag704, ptr %push_tag_slot707, align 4
  %sp_inc708 = add i32 %sp705, 1
  store i32 %sp_inc708, ptr %sp, align 4
  %sp709 = load i32, ptr %sp, align 4
  %push_slot710 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp709
  store double 0.000000e+00, ptr %push_slot710, align 8
  %push_tag_slot711 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp709
  store i32 0, ptr %push_tag_slot711, align 4
  %sp_inc712 = add i32 %sp709, 1
  store i32 %sp_inc712, ptr %sp, align 4
  %sp713 = load i32, ptr %sp, align 4
  %sp_dec714 = sub i32 %sp713, 1
  store i32 %sp_dec714, ptr %sp, align 4
  %pop_slot715 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec714
  %pop_val716 = load double, ptr %pop_slot715, align 8
  %pop_tag_slot717 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec714
  %pop_tag718 = load i32, ptr %pop_tag_slot717, align 4
  %sp719 = load i32, ptr %sp, align 4
  %sp_dec720 = sub i32 %sp719, 1
  store i32 %sp_dec720, ptr %sp, align 4
  %pop_slot721 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec720
  %pop_val722 = load double, ptr %pop_slot721, align 8
  %pop_tag_slot723 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec720
  %pop_tag724 = load i32, ptr %pop_tag_slot723, align 4
  %subscr_index725 = fptoui double %pop_val716 to i32
  %list_load_id726 = fptoui double %pop_val722 to i32
  %list_value_base_slot727 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id726
  %list_value_base728 = load ptr, ptr %list_value_base_slot727, align 8
  %list_value_ptr729 = getelementptr inbounds double, ptr %list_value_base728, i32 %subscr_index725
  %list_tag_base_slot730 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id726
  %list_tag_base731 = load ptr, ptr %list_tag_base_slot730, align 8
  %list_tag_ptr732 = getelementptr inbounds i32, ptr %list_tag_base731, i32 %subscr_index725
  %list_value733 = load double, ptr %list_value_ptr729, align 8
  %list_tag734 = load i32, ptr %list_tag_ptr732, align 4
  %sp735 = load i32, ptr %sp, align 4
  %push_slot736 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp735
  store double %list_value733, ptr %push_slot736, align 8
  %push_tag_slot737 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp735
  store i32 %list_tag734, ptr %push_tag_slot737, align 4
  %sp_inc738 = add i32 %sp735, 1
  store i32 %sp_inc738, ptr %sp, align 4
  %load_var739 = load double, ptr %row_ptr, align 8
  %load_tag740 = load i32, ptr %row_tag_ptr, align 4
  %sp741 = load i32, ptr %sp, align 4
  %push_slot742 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp741
  store double %load_var739, ptr %push_slot742, align 8
  %push_tag_slot743 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp741
  store i32 %load_tag740, ptr %push_tag_slot743, align 4
  %sp_inc744 = add i32 %sp741, 1
  store i32 %sp_inc744, ptr %sp, align 4
  %sp745 = load i32, ptr %sp, align 4
  %push_slot746 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp745
  store double 1.000000e+00, ptr %push_slot746, align 8
  %push_tag_slot747 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp745
  store i32 0, ptr %push_tag_slot747, align 4
  %sp_inc748 = add i32 %sp745, 1
  store i32 %sp_inc748, ptr %sp, align 4
  %sp749 = load i32, ptr %sp, align 4
  %sp_dec750 = sub i32 %sp749, 1
  store i32 %sp_dec750, ptr %sp, align 4
  %pop_slot751 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec750
  %pop_val752 = load double, ptr %pop_slot751, align 8
  %pop_tag_slot753 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec750
  %pop_tag754 = load i32, ptr %pop_tag_slot753, align 4
  %sp755 = load i32, ptr %sp, align 4
  %sp_dec756 = sub i32 %sp755, 1
  store i32 %sp_dec756, ptr %sp, align 4
  %pop_slot757 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec756
  %pop_val758 = load double, ptr %pop_slot757, align 8
  %pop_tag_slot759 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec756
  %pop_tag760 = load i32, ptr %pop_tag_slot759, align 4
  %subscr_index761 = fptoui double %pop_val752 to i32
  %list_load_id762 = fptoui double %pop_val758 to i32
  %list_value_base_slot763 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id762
  %list_value_base764 = load ptr, ptr %list_value_base_slot763, align 8
  %list_value_ptr765 = getelementptr inbounds double, ptr %list_value_base764, i32 %subscr_index761
  %list_tag_base_slot766 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id762
  %list_tag_base767 = load ptr, ptr %list_tag_base_slot766, align 8
  %list_tag_ptr768 = getelementptr inbounds i32, ptr %list_tag_base767, i32 %subscr_index761
  %list_value769 = load double, ptr %list_value_ptr765, align 8
  %list_tag770 = load i32, ptr %list_tag_ptr768, align 4
  %sp771 = load i32, ptr %sp, align 4
  %push_slot772 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp771
  store double %list_value769, ptr %push_slot772, align 8
  %push_tag_slot773 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp771
  store i32 %list_tag770, ptr %push_tag_slot773, align 4
  %sp_inc774 = add i32 %sp771, 1
  store i32 %sp_inc774, ptr %sp, align 4
  %sp775 = load i32, ptr %sp, align 4
  %sp_dec776 = sub i32 %sp775, 1
  store i32 %sp_dec776, ptr %sp, align 4
  %pop_slot777 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec776
  %pop_val778 = load double, ptr %pop_slot777, align 8
  %pop_tag_slot779 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec776
  %pop_tag780 = load i32, ptr %pop_tag_slot779, align 4
  %sp781 = load i32, ptr %sp, align 4
  %sp_dec782 = sub i32 %sp781, 1
  store i32 %sp_dec782, ptr %sp, align 4
  %pop_slot783 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec782
  %pop_val784 = load double, ptr %pop_slot783, align 8
  %pop_tag_slot785 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec782
  %pop_tag786 = load i32, ptr %pop_tag_slot785, align 4
  %fadd = fadd double %pop_val784, %pop_val778
  %sp787 = load i32, ptr %sp, align 4
  %push_slot788 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp787
  store double %fadd, ptr %push_slot788, align 8
  %push_tag_slot789 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp787
  store i32 0, ptr %push_tag_slot789, align 4
  %sp_inc790 = add i32 %sp787, 1
  store i32 %sp_inc790, ptr %sp, align 4
  %sp791 = load i32, ptr %sp, align 4
  %sp_dec792 = sub i32 %sp791, 1
  store i32 %sp_dec792, ptr %sp, align 4
  %pop_slot793 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec792
  %pop_val794 = load double, ptr %pop_slot793, align 8
  %pop_tag_slot795 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec792
  %pop_tag796 = load i32, ptr %pop_tag_slot795, align 4
  %sp797 = load i32, ptr %sp, align 4
  %sp_dec798 = sub i32 %sp797, 1
  store i32 %sp_dec798, ptr %sp, align 4
  %pop_slot799 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec798
  %pop_val800 = load double, ptr %pop_slot799, align 8
  %pop_tag_slot801 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec798
  %pop_tag802 = load i32, ptr %pop_tag_slot801, align 4
  %append_list_id803 = fptoui double %pop_val800 to i32
  %list_length_ptr804 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id803
  %list_len805 = load i32, ptr %list_length_ptr804, align 4
  %capacity_list_id806 = fptoui double %pop_val800 to i32
  %list_capacity_ptr807 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id806
  %list_capacity808 = load i32, ptr %list_capacity_ptr807, align 4
  %list_needs_growth809 = icmp uge i32 %list_len805, %list_capacity808
  br i1 %list_needs_growth809, label %list_grow810, label %list_grow_after811

b148:                                             ; preds = %b88
  %load_var842 = load double, ptr %row_sums_ptr, align 8
  %load_tag843 = load i32, ptr %row_sums_tag_ptr, align 4
  %sp844 = load i32, ptr %sp, align 4
  %push_slot845 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp844
  store double %load_var842, ptr %push_slot845, align 8
  %push_tag_slot846 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp844
  store i32 %load_tag843, ptr %push_tag_slot846, align 4
  %sp_inc847 = add i32 %sp844, 1
  store i32 %sp_inc847, ptr %sp, align 4
  %sp848 = load i32, ptr %sp, align 4
  %sp_dec849 = sub i32 %sp848, 1
  store i32 %sp_dec849, ptr %sp, align 4
  %pop_slot850 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec849
  %pop_val851 = load double, ptr %pop_slot850, align 8
  %pop_tag_slot852 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec849
  %pop_tag853 = load i32, ptr %pop_tag_slot852, align 4
  %iter154_current = alloca double, align 8
  %iter154_end = alloca double, align 8
  store double 0.000000e+00, ptr %iter154_current, align 8
  %list_len_id854 = fptoui double %pop_val851 to i32
  %list_length_ptr855 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id854
  %list_len856 = load i32, ptr %list_length_ptr855, align 4
  %list_iter_len_f64857 = uitofp i32 %list_len856 to double
  %iterable_is_list858 = icmp eq i32 %pop_tag853, 5
  %iter_end_value859 = select i1 %iterable_is_list858, double %list_iter_len_f64857, double %pop_val851
  store double %iter_end_value859, ptr %iter154_end, align 8
  %sp860 = load i32, ptr %sp, align 4
  %push_slot861 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp860
  store double %pop_val851, ptr %push_slot861, align 8
  %push_tag_slot862 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp860
  store i32 %pop_tag853, ptr %push_tag_slot862, align 4
  %sp_inc863 = add i32 %sp860, 1
  store i32 %sp_inc863, ptr %sp, align 4
  br label %b154

b154:                                             ; preds = %print_after923, %b148
  %sp864 = load i32, ptr %sp, align 4
  %sp_dec865 = sub i32 %sp864, 1
  store i32 %sp_dec865, ptr %sp, align 4
  %pop_slot866 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec865
  %pop_val867 = load double, ptr %pop_slot866, align 8
  %pop_tag_slot868 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec865
  %pop_tag869 = load i32, ptr %pop_tag_slot868, align 4
  %iter_current870 = load double, ptr %iter154_current, align 8
  %iter_end871 = load double, ptr %iter154_end, align 8
  %iter_has_next872 = fcmp olt double %iter_current870, %iter_end871
  br i1 %iter_has_next872, label %for154_yield, label %b178

b158:                                             ; preds = %iter_yield_after880
  %sp900 = load i32, ptr %sp, align 4
  %sp_dec901 = sub i32 %sp900, 1
  store i32 %sp_dec901, ptr %sp, align 4
  %pop_slot902 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec901
  %pop_val903 = load double, ptr %pop_slot902, align 8
  %pop_tag_slot904 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec901
  %pop_tag905 = load i32, ptr %pop_tag_slot904, align 4
  store double %pop_val903, ptr %s_ptr, align 8
  store i32 %pop_tag905, ptr %s_tag_ptr, align 4
  %load_var906 = load double, ptr %s_ptr, align 8
  %load_tag907 = load i32, ptr %s_tag_ptr, align 4
  %sp908 = load i32, ptr %sp, align 4
  %push_slot909 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp908
  store double %load_var906, ptr %push_slot909, align 8
  %push_tag_slot910 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp908
  store i32 %load_tag907, ptr %push_tag_slot910, align 4
  %sp_inc911 = add i32 %sp908, 1
  store i32 %sp_inc911, ptr %sp, align 4
  %sp912 = load i32, ptr %sp, align 4
  %sp_dec913 = sub i32 %sp912, 1
  store i32 %sp_dec913, ptr %sp, align 4
  %pop_slot914 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec913
  %pop_val915 = load double, ptr %pop_slot914, align 8
  %pop_tag_slot916 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec913
  %pop_tag917 = load i32, ptr %pop_tag_slot916, align 4
  %is_bool924 = icmp eq i32 %pop_tag917, 1
  br i1 %is_bool924, label %print_bool918, label %print_dispatch_non_bool925

b178:                                             ; preds = %b154
  %return_value = alloca double, align 8
  store double 0.000000e+00, ptr %return_value, align 8
  %list_free_count = load i32, ptr %next_list_id, align 4
  %list_free_i = alloca i32, align 4
  store i32 0, ptr %list_free_i, align 4
  br label %list_free_cond

list_grow:                                        ; preds = %b0
  %list_capacity_doubled = mul i32 %list_capacity, 2
  %list_required_capacity = add i32 %list_len, 1
  %list_doubled_enough = icmp uge i32 %list_capacity_doubled, %list_required_capacity
  %list_new_capacity = select i1 %list_doubled_enough, i32 %list_capacity_doubled, i32 %list_required_capacity
  %list_value_bytes = mul i32 %list_new_capacity, 8
  %list_tag_bytes = mul i32 %list_new_capacity, 4
  %list_value_base_slot16 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id
  %list_tag_base_slot17 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id
  %old_list_values = load ptr, ptr %list_value_base_slot16, align 8
  %old_list_tags = load ptr, ptr %list_tag_base_slot17, align 8
  %new_list_values = call ptr @realloc(ptr %old_list_values, i32 %list_value_bytes)
  %new_list_tags = call ptr @realloc(ptr %old_list_tags, i32 %list_tag_bytes)
  store ptr %new_list_values, ptr %list_value_base_slot16, align 8
  store ptr %new_list_tags, ptr %list_tag_base_slot17, align 8
  store i32 %list_new_capacity, ptr %list_capacity_ptr15, align 4
  br label %list_grow_after

list_grow_after:                                  ; preds = %list_grow, %b0
  %list_store_id = fptoui double %list_id_f64 to i32
  %list_value_base_slot18 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id
  %list_value_base = load ptr, ptr %list_value_base_slot18, align 8
  %list_value_ptr = getelementptr inbounds double, ptr %list_value_base, i32 %list_len
  %list_tag_base_slot19 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id
  %list_tag_base = load ptr, ptr %list_tag_base_slot19, align 8
  %list_tag_ptr = getelementptr inbounds i32, ptr %list_tag_base, i32 %list_len
  store double %pop_val10, ptr %list_value_ptr, align 8
  store i32 %pop_tag12, ptr %list_tag_ptr, align 4
  %list_len_inc = add i32 %list_len, 1
  store i32 %list_len_inc, ptr %list_length_ptr14, align 4
  %append_list_id20 = fptoui double %list_id_f64 to i32
  %list_length_ptr21 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id20
  %list_len22 = load i32, ptr %list_length_ptr21, align 4
  %capacity_list_id23 = fptoui double %list_id_f64 to i32
  %list_capacity_ptr24 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id23
  %list_capacity25 = load i32, ptr %list_capacity_ptr24, align 4
  %list_needs_growth26 = icmp uge i32 %list_len22, %list_capacity25
  br i1 %list_needs_growth26, label %list_grow27, label %list_grow_after28

list_grow27:                                      ; preds = %list_grow_after
  %list_capacity_doubled29 = mul i32 %list_capacity25, 2
  %list_required_capacity30 = add i32 %list_len22, 1
  %list_doubled_enough31 = icmp uge i32 %list_capacity_doubled29, %list_required_capacity30
  %list_new_capacity32 = select i1 %list_doubled_enough31, i32 %list_capacity_doubled29, i32 %list_required_capacity30
  %list_value_bytes33 = mul i32 %list_new_capacity32, 8
  %list_tag_bytes34 = mul i32 %list_new_capacity32, 4
  %list_value_base_slot35 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id23
  %list_tag_base_slot36 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id23
  %old_list_values37 = load ptr, ptr %list_value_base_slot35, align 8
  %old_list_tags38 = load ptr, ptr %list_tag_base_slot36, align 8
  %new_list_values39 = call ptr @realloc(ptr %old_list_values37, i32 %list_value_bytes33)
  %new_list_tags40 = call ptr @realloc(ptr %old_list_tags38, i32 %list_tag_bytes34)
  store ptr %new_list_values39, ptr %list_value_base_slot35, align 8
  store ptr %new_list_tags40, ptr %list_tag_base_slot36, align 8
  store i32 %list_new_capacity32, ptr %list_capacity_ptr24, align 4
  br label %list_grow_after28

list_grow_after28:                                ; preds = %list_grow27, %list_grow_after
  %list_store_id41 = fptoui double %list_id_f64 to i32
  %list_value_base_slot42 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id41
  %list_value_base43 = load ptr, ptr %list_value_base_slot42, align 8
  %list_value_ptr44 = getelementptr inbounds double, ptr %list_value_base43, i32 %list_len22
  %list_tag_base_slot45 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id41
  %list_tag_base46 = load ptr, ptr %list_tag_base_slot45, align 8
  %list_tag_ptr47 = getelementptr inbounds i32, ptr %list_tag_base46, i32 %list_len22
  store double %pop_val, ptr %list_value_ptr44, align 8
  store i32 %pop_tag, ptr %list_tag_ptr47, align 4
  %list_len_inc48 = add i32 %list_len22, 1
  store i32 %list_len_inc48, ptr %list_length_ptr21, align 4
  %sp49 = load i32, ptr %sp, align 4
  %push_slot50 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp49
  store double %list_id_f64, ptr %push_slot50, align 8
  %push_tag_slot51 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp49
  store i32 5, ptr %push_tag_slot51, align 4
  %sp_inc52 = add i32 %sp49, 1
  store i32 %sp_inc52, ptr %sp, align 4
  %sp53 = load i32, ptr %sp, align 4
  %push_slot54 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp53
  store double 3.000000e+00, ptr %push_slot54, align 8
  %push_tag_slot55 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp53
  store i32 0, ptr %push_tag_slot55, align 4
  %sp_inc56 = add i32 %sp53, 1
  store i32 %sp_inc56, ptr %sp, align 4
  %sp57 = load i32, ptr %sp, align 4
  %push_slot58 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp57
  store double 4.000000e+00, ptr %push_slot58, align 8
  %push_tag_slot59 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp57
  store i32 0, ptr %push_tag_slot59, align 4
  %sp_inc60 = add i32 %sp57, 1
  store i32 %sp_inc60, ptr %sp, align 4
  %sp61 = load i32, ptr %sp, align 4
  %sp_dec62 = sub i32 %sp61, 1
  store i32 %sp_dec62, ptr %sp, align 4
  %pop_slot63 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec62
  %pop_val64 = load double, ptr %pop_slot63, align 8
  %pop_tag_slot65 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec62
  %pop_tag66 = load i32, ptr %pop_tag_slot65, align 4
  %sp67 = load i32, ptr %sp, align 4
  %sp_dec68 = sub i32 %sp67, 1
  store i32 %sp_dec68, ptr %sp, align 4
  %pop_slot69 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec68
  %pop_val70 = load double, ptr %pop_slot69, align 8
  %pop_tag_slot71 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec68
  %pop_tag72 = load i32, ptr %pop_tag_slot71, align 4
  %list_id73 = load i32, ptr %next_list_id, align 4
  %next_list_id74 = add i32 %list_id73, 1
  store i32 %next_list_id74, ptr %next_list_id, align 4
  %list_length_ptr75 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_id73
  store i32 0, ptr %list_length_ptr75, align 4
  %list_capacity_ptr76 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %list_id73
  store i32 8, ptr %list_capacity_ptr76, align 4
  %list_values_alloc77 = call ptr @malloc(i32 64)
  %list_tags_alloc78 = call ptr @malloc(i32 32)
  %list_value_base_slot79 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_id73
  %list_tag_base_slot80 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_id73
  store ptr %list_values_alloc77, ptr %list_value_base_slot79, align 8
  store ptr %list_tags_alloc78, ptr %list_tag_base_slot80, align 8
  %list_id_f6481 = uitofp i32 %list_id73 to double
  %append_list_id82 = fptoui double %list_id_f6481 to i32
  %list_length_ptr83 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id82
  %list_len84 = load i32, ptr %list_length_ptr83, align 4
  %capacity_list_id85 = fptoui double %list_id_f6481 to i32
  %list_capacity_ptr86 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id85
  %list_capacity87 = load i32, ptr %list_capacity_ptr86, align 4
  %list_needs_growth88 = icmp uge i32 %list_len84, %list_capacity87
  br i1 %list_needs_growth88, label %list_grow89, label %list_grow_after90

list_grow89:                                      ; preds = %list_grow_after28
  %list_capacity_doubled91 = mul i32 %list_capacity87, 2
  %list_required_capacity92 = add i32 %list_len84, 1
  %list_doubled_enough93 = icmp uge i32 %list_capacity_doubled91, %list_required_capacity92
  %list_new_capacity94 = select i1 %list_doubled_enough93, i32 %list_capacity_doubled91, i32 %list_required_capacity92
  %list_value_bytes95 = mul i32 %list_new_capacity94, 8
  %list_tag_bytes96 = mul i32 %list_new_capacity94, 4
  %list_value_base_slot97 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id85
  %list_tag_base_slot98 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id85
  %old_list_values99 = load ptr, ptr %list_value_base_slot97, align 8
  %old_list_tags100 = load ptr, ptr %list_tag_base_slot98, align 8
  %new_list_values101 = call ptr @realloc(ptr %old_list_values99, i32 %list_value_bytes95)
  %new_list_tags102 = call ptr @realloc(ptr %old_list_tags100, i32 %list_tag_bytes96)
  store ptr %new_list_values101, ptr %list_value_base_slot97, align 8
  store ptr %new_list_tags102, ptr %list_tag_base_slot98, align 8
  store i32 %list_new_capacity94, ptr %list_capacity_ptr86, align 4
  br label %list_grow_after90

list_grow_after90:                                ; preds = %list_grow89, %list_grow_after28
  %list_store_id103 = fptoui double %list_id_f6481 to i32
  %list_value_base_slot104 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id103
  %list_value_base105 = load ptr, ptr %list_value_base_slot104, align 8
  %list_value_ptr106 = getelementptr inbounds double, ptr %list_value_base105, i32 %list_len84
  %list_tag_base_slot107 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id103
  %list_tag_base108 = load ptr, ptr %list_tag_base_slot107, align 8
  %list_tag_ptr109 = getelementptr inbounds i32, ptr %list_tag_base108, i32 %list_len84
  store double %pop_val70, ptr %list_value_ptr106, align 8
  store i32 %pop_tag72, ptr %list_tag_ptr109, align 4
  %list_len_inc110 = add i32 %list_len84, 1
  store i32 %list_len_inc110, ptr %list_length_ptr83, align 4
  %append_list_id111 = fptoui double %list_id_f6481 to i32
  %list_length_ptr112 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id111
  %list_len113 = load i32, ptr %list_length_ptr112, align 4
  %capacity_list_id114 = fptoui double %list_id_f6481 to i32
  %list_capacity_ptr115 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id114
  %list_capacity116 = load i32, ptr %list_capacity_ptr115, align 4
  %list_needs_growth117 = icmp uge i32 %list_len113, %list_capacity116
  br i1 %list_needs_growth117, label %list_grow118, label %list_grow_after119

list_grow118:                                     ; preds = %list_grow_after90
  %list_capacity_doubled120 = mul i32 %list_capacity116, 2
  %list_required_capacity121 = add i32 %list_len113, 1
  %list_doubled_enough122 = icmp uge i32 %list_capacity_doubled120, %list_required_capacity121
  %list_new_capacity123 = select i1 %list_doubled_enough122, i32 %list_capacity_doubled120, i32 %list_required_capacity121
  %list_value_bytes124 = mul i32 %list_new_capacity123, 8
  %list_tag_bytes125 = mul i32 %list_new_capacity123, 4
  %list_value_base_slot126 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id114
  %list_tag_base_slot127 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id114
  %old_list_values128 = load ptr, ptr %list_value_base_slot126, align 8
  %old_list_tags129 = load ptr, ptr %list_tag_base_slot127, align 8
  %new_list_values130 = call ptr @realloc(ptr %old_list_values128, i32 %list_value_bytes124)
  %new_list_tags131 = call ptr @realloc(ptr %old_list_tags129, i32 %list_tag_bytes125)
  store ptr %new_list_values130, ptr %list_value_base_slot126, align 8
  store ptr %new_list_tags131, ptr %list_tag_base_slot127, align 8
  store i32 %list_new_capacity123, ptr %list_capacity_ptr115, align 4
  br label %list_grow_after119

list_grow_after119:                               ; preds = %list_grow118, %list_grow_after90
  %list_store_id132 = fptoui double %list_id_f6481 to i32
  %list_value_base_slot133 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id132
  %list_value_base134 = load ptr, ptr %list_value_base_slot133, align 8
  %list_value_ptr135 = getelementptr inbounds double, ptr %list_value_base134, i32 %list_len113
  %list_tag_base_slot136 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id132
  %list_tag_base137 = load ptr, ptr %list_tag_base_slot136, align 8
  %list_tag_ptr138 = getelementptr inbounds i32, ptr %list_tag_base137, i32 %list_len113
  store double %pop_val64, ptr %list_value_ptr135, align 8
  store i32 %pop_tag66, ptr %list_tag_ptr138, align 4
  %list_len_inc139 = add i32 %list_len113, 1
  store i32 %list_len_inc139, ptr %list_length_ptr112, align 4
  %sp140 = load i32, ptr %sp, align 4
  %push_slot141 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp140
  store double %list_id_f6481, ptr %push_slot141, align 8
  %push_tag_slot142 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp140
  store i32 5, ptr %push_tag_slot142, align 4
  %sp_inc143 = add i32 %sp140, 1
  store i32 %sp_inc143, ptr %sp, align 4
  %sp144 = load i32, ptr %sp, align 4
  %push_slot145 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp144
  store double 5.000000e+00, ptr %push_slot145, align 8
  %push_tag_slot146 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp144
  store i32 0, ptr %push_tag_slot146, align 4
  %sp_inc147 = add i32 %sp144, 1
  store i32 %sp_inc147, ptr %sp, align 4
  %sp148 = load i32, ptr %sp, align 4
  %push_slot149 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp148
  store double 6.000000e+00, ptr %push_slot149, align 8
  %push_tag_slot150 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp148
  store i32 0, ptr %push_tag_slot150, align 4
  %sp_inc151 = add i32 %sp148, 1
  store i32 %sp_inc151, ptr %sp, align 4
  %sp152 = load i32, ptr %sp, align 4
  %sp_dec153 = sub i32 %sp152, 1
  store i32 %sp_dec153, ptr %sp, align 4
  %pop_slot154 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec153
  %pop_val155 = load double, ptr %pop_slot154, align 8
  %pop_tag_slot156 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec153
  %pop_tag157 = load i32, ptr %pop_tag_slot156, align 4
  %sp158 = load i32, ptr %sp, align 4
  %sp_dec159 = sub i32 %sp158, 1
  store i32 %sp_dec159, ptr %sp, align 4
  %pop_slot160 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec159
  %pop_val161 = load double, ptr %pop_slot160, align 8
  %pop_tag_slot162 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec159
  %pop_tag163 = load i32, ptr %pop_tag_slot162, align 4
  %list_id164 = load i32, ptr %next_list_id, align 4
  %next_list_id165 = add i32 %list_id164, 1
  store i32 %next_list_id165, ptr %next_list_id, align 4
  %list_length_ptr166 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_id164
  store i32 0, ptr %list_length_ptr166, align 4
  %list_capacity_ptr167 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %list_id164
  store i32 8, ptr %list_capacity_ptr167, align 4
  %list_values_alloc168 = call ptr @malloc(i32 64)
  %list_tags_alloc169 = call ptr @malloc(i32 32)
  %list_value_base_slot170 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_id164
  %list_tag_base_slot171 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_id164
  store ptr %list_values_alloc168, ptr %list_value_base_slot170, align 8
  store ptr %list_tags_alloc169, ptr %list_tag_base_slot171, align 8
  %list_id_f64172 = uitofp i32 %list_id164 to double
  %append_list_id173 = fptoui double %list_id_f64172 to i32
  %list_length_ptr174 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id173
  %list_len175 = load i32, ptr %list_length_ptr174, align 4
  %capacity_list_id176 = fptoui double %list_id_f64172 to i32
  %list_capacity_ptr177 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id176
  %list_capacity178 = load i32, ptr %list_capacity_ptr177, align 4
  %list_needs_growth179 = icmp uge i32 %list_len175, %list_capacity178
  br i1 %list_needs_growth179, label %list_grow180, label %list_grow_after181

list_grow180:                                     ; preds = %list_grow_after119
  %list_capacity_doubled182 = mul i32 %list_capacity178, 2
  %list_required_capacity183 = add i32 %list_len175, 1
  %list_doubled_enough184 = icmp uge i32 %list_capacity_doubled182, %list_required_capacity183
  %list_new_capacity185 = select i1 %list_doubled_enough184, i32 %list_capacity_doubled182, i32 %list_required_capacity183
  %list_value_bytes186 = mul i32 %list_new_capacity185, 8
  %list_tag_bytes187 = mul i32 %list_new_capacity185, 4
  %list_value_base_slot188 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id176
  %list_tag_base_slot189 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id176
  %old_list_values190 = load ptr, ptr %list_value_base_slot188, align 8
  %old_list_tags191 = load ptr, ptr %list_tag_base_slot189, align 8
  %new_list_values192 = call ptr @realloc(ptr %old_list_values190, i32 %list_value_bytes186)
  %new_list_tags193 = call ptr @realloc(ptr %old_list_tags191, i32 %list_tag_bytes187)
  store ptr %new_list_values192, ptr %list_value_base_slot188, align 8
  store ptr %new_list_tags193, ptr %list_tag_base_slot189, align 8
  store i32 %list_new_capacity185, ptr %list_capacity_ptr177, align 4
  br label %list_grow_after181

list_grow_after181:                               ; preds = %list_grow180, %list_grow_after119
  %list_store_id194 = fptoui double %list_id_f64172 to i32
  %list_value_base_slot195 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id194
  %list_value_base196 = load ptr, ptr %list_value_base_slot195, align 8
  %list_value_ptr197 = getelementptr inbounds double, ptr %list_value_base196, i32 %list_len175
  %list_tag_base_slot198 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id194
  %list_tag_base199 = load ptr, ptr %list_tag_base_slot198, align 8
  %list_tag_ptr200 = getelementptr inbounds i32, ptr %list_tag_base199, i32 %list_len175
  store double %pop_val161, ptr %list_value_ptr197, align 8
  store i32 %pop_tag163, ptr %list_tag_ptr200, align 4
  %list_len_inc201 = add i32 %list_len175, 1
  store i32 %list_len_inc201, ptr %list_length_ptr174, align 4
  %append_list_id202 = fptoui double %list_id_f64172 to i32
  %list_length_ptr203 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id202
  %list_len204 = load i32, ptr %list_length_ptr203, align 4
  %capacity_list_id205 = fptoui double %list_id_f64172 to i32
  %list_capacity_ptr206 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id205
  %list_capacity207 = load i32, ptr %list_capacity_ptr206, align 4
  %list_needs_growth208 = icmp uge i32 %list_len204, %list_capacity207
  br i1 %list_needs_growth208, label %list_grow209, label %list_grow_after210

list_grow209:                                     ; preds = %list_grow_after181
  %list_capacity_doubled211 = mul i32 %list_capacity207, 2
  %list_required_capacity212 = add i32 %list_len204, 1
  %list_doubled_enough213 = icmp uge i32 %list_capacity_doubled211, %list_required_capacity212
  %list_new_capacity214 = select i1 %list_doubled_enough213, i32 %list_capacity_doubled211, i32 %list_required_capacity212
  %list_value_bytes215 = mul i32 %list_new_capacity214, 8
  %list_tag_bytes216 = mul i32 %list_new_capacity214, 4
  %list_value_base_slot217 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id205
  %list_tag_base_slot218 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id205
  %old_list_values219 = load ptr, ptr %list_value_base_slot217, align 8
  %old_list_tags220 = load ptr, ptr %list_tag_base_slot218, align 8
  %new_list_values221 = call ptr @realloc(ptr %old_list_values219, i32 %list_value_bytes215)
  %new_list_tags222 = call ptr @realloc(ptr %old_list_tags220, i32 %list_tag_bytes216)
  store ptr %new_list_values221, ptr %list_value_base_slot217, align 8
  store ptr %new_list_tags222, ptr %list_tag_base_slot218, align 8
  store i32 %list_new_capacity214, ptr %list_capacity_ptr206, align 4
  br label %list_grow_after210

list_grow_after210:                               ; preds = %list_grow209, %list_grow_after181
  %list_store_id223 = fptoui double %list_id_f64172 to i32
  %list_value_base_slot224 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id223
  %list_value_base225 = load ptr, ptr %list_value_base_slot224, align 8
  %list_value_ptr226 = getelementptr inbounds double, ptr %list_value_base225, i32 %list_len204
  %list_tag_base_slot227 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id223
  %list_tag_base228 = load ptr, ptr %list_tag_base_slot227, align 8
  %list_tag_ptr229 = getelementptr inbounds i32, ptr %list_tag_base228, i32 %list_len204
  store double %pop_val155, ptr %list_value_ptr226, align 8
  store i32 %pop_tag157, ptr %list_tag_ptr229, align 4
  %list_len_inc230 = add i32 %list_len204, 1
  store i32 %list_len_inc230, ptr %list_length_ptr203, align 4
  %sp231 = load i32, ptr %sp, align 4
  %push_slot232 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp231
  store double %list_id_f64172, ptr %push_slot232, align 8
  %push_tag_slot233 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp231
  store i32 5, ptr %push_tag_slot233, align 4
  %sp_inc234 = add i32 %sp231, 1
  store i32 %sp_inc234, ptr %sp, align 4
  %sp235 = load i32, ptr %sp, align 4
  %sp_dec236 = sub i32 %sp235, 1
  store i32 %sp_dec236, ptr %sp, align 4
  %pop_slot237 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec236
  %pop_val238 = load double, ptr %pop_slot237, align 8
  %pop_tag_slot239 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec236
  %pop_tag240 = load i32, ptr %pop_tag_slot239, align 4
  %sp241 = load i32, ptr %sp, align 4
  %sp_dec242 = sub i32 %sp241, 1
  store i32 %sp_dec242, ptr %sp, align 4
  %pop_slot243 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec242
  %pop_val244 = load double, ptr %pop_slot243, align 8
  %pop_tag_slot245 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec242
  %pop_tag246 = load i32, ptr %pop_tag_slot245, align 4
  %sp247 = load i32, ptr %sp, align 4
  %sp_dec248 = sub i32 %sp247, 1
  store i32 %sp_dec248, ptr %sp, align 4
  %pop_slot249 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec248
  %pop_val250 = load double, ptr %pop_slot249, align 8
  %pop_tag_slot251 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec248
  %pop_tag252 = load i32, ptr %pop_tag_slot251, align 4
  %list_id253 = load i32, ptr %next_list_id, align 4
  %next_list_id254 = add i32 %list_id253, 1
  store i32 %next_list_id254, ptr %next_list_id, align 4
  %list_length_ptr255 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_id253
  store i32 0, ptr %list_length_ptr255, align 4
  %list_capacity_ptr256 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %list_id253
  store i32 8, ptr %list_capacity_ptr256, align 4
  %list_values_alloc257 = call ptr @malloc(i32 64)
  %list_tags_alloc258 = call ptr @malloc(i32 32)
  %list_value_base_slot259 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_id253
  %list_tag_base_slot260 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_id253
  store ptr %list_values_alloc257, ptr %list_value_base_slot259, align 8
  store ptr %list_tags_alloc258, ptr %list_tag_base_slot260, align 8
  %list_id_f64261 = uitofp i32 %list_id253 to double
  %append_list_id262 = fptoui double %list_id_f64261 to i32
  %list_length_ptr263 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id262
  %list_len264 = load i32, ptr %list_length_ptr263, align 4
  %capacity_list_id265 = fptoui double %list_id_f64261 to i32
  %list_capacity_ptr266 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id265
  %list_capacity267 = load i32, ptr %list_capacity_ptr266, align 4
  %list_needs_growth268 = icmp uge i32 %list_len264, %list_capacity267
  br i1 %list_needs_growth268, label %list_grow269, label %list_grow_after270

list_grow269:                                     ; preds = %list_grow_after210
  %list_capacity_doubled271 = mul i32 %list_capacity267, 2
  %list_required_capacity272 = add i32 %list_len264, 1
  %list_doubled_enough273 = icmp uge i32 %list_capacity_doubled271, %list_required_capacity272
  %list_new_capacity274 = select i1 %list_doubled_enough273, i32 %list_capacity_doubled271, i32 %list_required_capacity272
  %list_value_bytes275 = mul i32 %list_new_capacity274, 8
  %list_tag_bytes276 = mul i32 %list_new_capacity274, 4
  %list_value_base_slot277 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id265
  %list_tag_base_slot278 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id265
  %old_list_values279 = load ptr, ptr %list_value_base_slot277, align 8
  %old_list_tags280 = load ptr, ptr %list_tag_base_slot278, align 8
  %new_list_values281 = call ptr @realloc(ptr %old_list_values279, i32 %list_value_bytes275)
  %new_list_tags282 = call ptr @realloc(ptr %old_list_tags280, i32 %list_tag_bytes276)
  store ptr %new_list_values281, ptr %list_value_base_slot277, align 8
  store ptr %new_list_tags282, ptr %list_tag_base_slot278, align 8
  store i32 %list_new_capacity274, ptr %list_capacity_ptr266, align 4
  br label %list_grow_after270

list_grow_after270:                               ; preds = %list_grow269, %list_grow_after210
  %list_store_id283 = fptoui double %list_id_f64261 to i32
  %list_value_base_slot284 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id283
  %list_value_base285 = load ptr, ptr %list_value_base_slot284, align 8
  %list_value_ptr286 = getelementptr inbounds double, ptr %list_value_base285, i32 %list_len264
  %list_tag_base_slot287 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id283
  %list_tag_base288 = load ptr, ptr %list_tag_base_slot287, align 8
  %list_tag_ptr289 = getelementptr inbounds i32, ptr %list_tag_base288, i32 %list_len264
  store double %pop_val250, ptr %list_value_ptr286, align 8
  store i32 %pop_tag252, ptr %list_tag_ptr289, align 4
  %list_len_inc290 = add i32 %list_len264, 1
  store i32 %list_len_inc290, ptr %list_length_ptr263, align 4
  %append_list_id291 = fptoui double %list_id_f64261 to i32
  %list_length_ptr292 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id291
  %list_len293 = load i32, ptr %list_length_ptr292, align 4
  %capacity_list_id294 = fptoui double %list_id_f64261 to i32
  %list_capacity_ptr295 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id294
  %list_capacity296 = load i32, ptr %list_capacity_ptr295, align 4
  %list_needs_growth297 = icmp uge i32 %list_len293, %list_capacity296
  br i1 %list_needs_growth297, label %list_grow298, label %list_grow_after299

list_grow298:                                     ; preds = %list_grow_after270
  %list_capacity_doubled300 = mul i32 %list_capacity296, 2
  %list_required_capacity301 = add i32 %list_len293, 1
  %list_doubled_enough302 = icmp uge i32 %list_capacity_doubled300, %list_required_capacity301
  %list_new_capacity303 = select i1 %list_doubled_enough302, i32 %list_capacity_doubled300, i32 %list_required_capacity301
  %list_value_bytes304 = mul i32 %list_new_capacity303, 8
  %list_tag_bytes305 = mul i32 %list_new_capacity303, 4
  %list_value_base_slot306 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id294
  %list_tag_base_slot307 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id294
  %old_list_values308 = load ptr, ptr %list_value_base_slot306, align 8
  %old_list_tags309 = load ptr, ptr %list_tag_base_slot307, align 8
  %new_list_values310 = call ptr @realloc(ptr %old_list_values308, i32 %list_value_bytes304)
  %new_list_tags311 = call ptr @realloc(ptr %old_list_tags309, i32 %list_tag_bytes305)
  store ptr %new_list_values310, ptr %list_value_base_slot306, align 8
  store ptr %new_list_tags311, ptr %list_tag_base_slot307, align 8
  store i32 %list_new_capacity303, ptr %list_capacity_ptr295, align 4
  br label %list_grow_after299

list_grow_after299:                               ; preds = %list_grow298, %list_grow_after270
  %list_store_id312 = fptoui double %list_id_f64261 to i32
  %list_value_base_slot313 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id312
  %list_value_base314 = load ptr, ptr %list_value_base_slot313, align 8
  %list_value_ptr315 = getelementptr inbounds double, ptr %list_value_base314, i32 %list_len293
  %list_tag_base_slot316 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id312
  %list_tag_base317 = load ptr, ptr %list_tag_base_slot316, align 8
  %list_tag_ptr318 = getelementptr inbounds i32, ptr %list_tag_base317, i32 %list_len293
  store double %pop_val244, ptr %list_value_ptr315, align 8
  store i32 %pop_tag246, ptr %list_tag_ptr318, align 4
  %list_len_inc319 = add i32 %list_len293, 1
  store i32 %list_len_inc319, ptr %list_length_ptr292, align 4
  %append_list_id320 = fptoui double %list_id_f64261 to i32
  %list_length_ptr321 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %append_list_id320
  %list_len322 = load i32, ptr %list_length_ptr321, align 4
  %capacity_list_id323 = fptoui double %list_id_f64261 to i32
  %list_capacity_ptr324 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %capacity_list_id323
  %list_capacity325 = load i32, ptr %list_capacity_ptr324, align 4
  %list_needs_growth326 = icmp uge i32 %list_len322, %list_capacity325
  br i1 %list_needs_growth326, label %list_grow327, label %list_grow_after328

list_grow327:                                     ; preds = %list_grow_after299
  %list_capacity_doubled329 = mul i32 %list_capacity325, 2
  %list_required_capacity330 = add i32 %list_len322, 1
  %list_doubled_enough331 = icmp uge i32 %list_capacity_doubled329, %list_required_capacity330
  %list_new_capacity332 = select i1 %list_doubled_enough331, i32 %list_capacity_doubled329, i32 %list_required_capacity330
  %list_value_bytes333 = mul i32 %list_new_capacity332, 8
  %list_tag_bytes334 = mul i32 %list_new_capacity332, 4
  %list_value_base_slot335 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id323
  %list_tag_base_slot336 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id323
  %old_list_values337 = load ptr, ptr %list_value_base_slot335, align 8
  %old_list_tags338 = load ptr, ptr %list_tag_base_slot336, align 8
  %new_list_values339 = call ptr @realloc(ptr %old_list_values337, i32 %list_value_bytes333)
  %new_list_tags340 = call ptr @realloc(ptr %old_list_tags338, i32 %list_tag_bytes334)
  store ptr %new_list_values339, ptr %list_value_base_slot335, align 8
  store ptr %new_list_tags340, ptr %list_tag_base_slot336, align 8
  store i32 %list_new_capacity332, ptr %list_capacity_ptr324, align 4
  br label %list_grow_after328

list_grow_after328:                               ; preds = %list_grow327, %list_grow_after299
  %list_store_id341 = fptoui double %list_id_f64261 to i32
  %list_value_base_slot342 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id341
  %list_value_base343 = load ptr, ptr %list_value_base_slot342, align 8
  %list_value_ptr344 = getelementptr inbounds double, ptr %list_value_base343, i32 %list_len322
  %list_tag_base_slot345 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id341
  %list_tag_base346 = load ptr, ptr %list_tag_base_slot345, align 8
  %list_tag_ptr347 = getelementptr inbounds i32, ptr %list_tag_base346, i32 %list_len322
  store double %pop_val238, ptr %list_value_ptr344, align 8
  store i32 %pop_tag240, ptr %list_tag_ptr347, align 4
  %list_len_inc348 = add i32 %list_len322, 1
  store i32 %list_len_inc348, ptr %list_length_ptr321, align 4
  %sp349 = load i32, ptr %sp, align 4
  %push_slot350 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp349
  store double %list_id_f64261, ptr %push_slot350, align 8
  %push_tag_slot351 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp349
  store i32 5, ptr %push_tag_slot351, align 4
  %sp_inc352 = add i32 %sp349, 1
  store i32 %sp_inc352, ptr %sp, align 4
  %sp353 = load i32, ptr %sp, align 4
  %sp_dec354 = sub i32 %sp353, 1
  store i32 %sp_dec354, ptr %sp, align 4
  %pop_slot355 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec354
  %pop_val356 = load double, ptr %pop_slot355, align 8
  %pop_tag_slot357 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec354
  %pop_tag358 = load i32, ptr %pop_tag_slot357, align 4
  store double %pop_val356, ptr %grid_ptr, align 8
  store i32 %pop_tag358, ptr %grid_tag_ptr, align 4
  %load_var = load double, ptr %grid_ptr, align 8
  %load_tag = load i32, ptr %grid_tag_ptr, align 4
  %sp359 = load i32, ptr %sp, align 4
  %push_slot360 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp359
  store double %load_var, ptr %push_slot360, align 8
  %push_tag_slot361 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp359
  store i32 %load_tag, ptr %push_tag_slot361, align 4
  %sp_inc362 = add i32 %sp359, 1
  store i32 %sp_inc362, ptr %sp, align 4
  %sp363 = load i32, ptr %sp, align 4
  %push_slot364 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp363
  store double 0.000000e+00, ptr %push_slot364, align 8
  %push_tag_slot365 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp363
  store i32 0, ptr %push_tag_slot365, align 4
  %sp_inc366 = add i32 %sp363, 1
  store i32 %sp_inc366, ptr %sp, align 4
  %sp367 = load i32, ptr %sp, align 4
  %sp_dec368 = sub i32 %sp367, 1
  store i32 %sp_dec368, ptr %sp, align 4
  %pop_slot369 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec368
  %pop_val370 = load double, ptr %pop_slot369, align 8
  %pop_tag_slot371 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec368
  %pop_tag372 = load i32, ptr %pop_tag_slot371, align 4
  %sp373 = load i32, ptr %sp, align 4
  %sp_dec374 = sub i32 %sp373, 1
  store i32 %sp_dec374, ptr %sp, align 4
  %pop_slot375 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec374
  %pop_val376 = load double, ptr %pop_slot375, align 8
  %pop_tag_slot377 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec374
  %pop_tag378 = load i32, ptr %pop_tag_slot377, align 4
  %subscr_index = fptoui double %pop_val370 to i32
  %list_load_id = fptoui double %pop_val376 to i32
  %list_value_base_slot379 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id
  %list_value_base380 = load ptr, ptr %list_value_base_slot379, align 8
  %list_value_ptr381 = getelementptr inbounds double, ptr %list_value_base380, i32 %subscr_index
  %list_tag_base_slot382 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id
  %list_tag_base383 = load ptr, ptr %list_tag_base_slot382, align 8
  %list_tag_ptr384 = getelementptr inbounds i32, ptr %list_tag_base383, i32 %subscr_index
  %list_value = load double, ptr %list_value_ptr381, align 8
  %list_tag = load i32, ptr %list_tag_ptr384, align 4
  %sp385 = load i32, ptr %sp, align 4
  %push_slot386 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp385
  store double %list_value, ptr %push_slot386, align 8
  %push_tag_slot387 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp385
  store i32 %list_tag, ptr %push_tag_slot387, align 4
  %sp_inc388 = add i32 %sp385, 1
  store i32 %sp_inc388, ptr %sp, align 4
  %sp389 = load i32, ptr %sp, align 4
  %push_slot390 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp389
  store double 1.000000e+00, ptr %push_slot390, align 8
  %push_tag_slot391 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp389
  store i32 0, ptr %push_tag_slot391, align 4
  %sp_inc392 = add i32 %sp389, 1
  store i32 %sp_inc392, ptr %sp, align 4
  %sp393 = load i32, ptr %sp, align 4
  %sp_dec394 = sub i32 %sp393, 1
  store i32 %sp_dec394, ptr %sp, align 4
  %pop_slot395 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec394
  %pop_val396 = load double, ptr %pop_slot395, align 8
  %pop_tag_slot397 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec394
  %pop_tag398 = load i32, ptr %pop_tag_slot397, align 4
  %sp399 = load i32, ptr %sp, align 4
  %sp_dec400 = sub i32 %sp399, 1
  store i32 %sp_dec400, ptr %sp, align 4
  %pop_slot401 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec400
  %pop_val402 = load double, ptr %pop_slot401, align 8
  %pop_tag_slot403 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec400
  %pop_tag404 = load i32, ptr %pop_tag_slot403, align 4
  %subscr_index405 = fptoui double %pop_val396 to i32
  %list_load_id406 = fptoui double %pop_val402 to i32
  %list_value_base_slot407 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id406
  %list_value_base408 = load ptr, ptr %list_value_base_slot407, align 8
  %list_value_ptr409 = getelementptr inbounds double, ptr %list_value_base408, i32 %subscr_index405
  %list_tag_base_slot410 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id406
  %list_tag_base411 = load ptr, ptr %list_tag_base_slot410, align 8
  %list_tag_ptr412 = getelementptr inbounds i32, ptr %list_tag_base411, i32 %subscr_index405
  %list_value413 = load double, ptr %list_value_ptr409, align 8
  %list_tag414 = load i32, ptr %list_tag_ptr412, align 4
  %sp415 = load i32, ptr %sp, align 4
  %push_slot416 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp415
  store double %list_value413, ptr %push_slot416, align 8
  %push_tag_slot417 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp415
  store i32 %list_tag414, ptr %push_tag_slot417, align 4
  %sp_inc418 = add i32 %sp415, 1
  store i32 %sp_inc418, ptr %sp, align 4
  %sp419 = load i32, ptr %sp, align 4
  %sp_dec420 = sub i32 %sp419, 1
  store i32 %sp_dec420, ptr %sp, align 4
  %pop_slot421 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec420
  %pop_val422 = load double, ptr %pop_slot421, align 8
  %pop_tag_slot423 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec420
  %pop_tag424 = load i32, ptr %pop_tag_slot423, align 4
  %is_bool = icmp eq i32 %pop_tag424, 1
  br i1 %is_bool, label %print_bool, label %print_dispatch_non_bool

print_bool:                                       ; preds = %list_grow_after328
  %bool_true = fcmp one double %pop_val422, 0.000000e+00
  br i1 %bool_true, label %print_true, label %print_false

print_string:                                     ; preds = %print_dispatch_non_dict
  %string_id = fptoui double %pop_val422 to i32
  switch i32 %string_id, label %print_string_default [
  ]

print_list:                                       ; preds = %print_dispatch_non_bool
  %print_list_open = call i32 (ptr, ...) @printf(ptr @list_open)
  %list_len_id = fptoui double %pop_val422 to i32
  %list_length_ptr425 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id
  %list_len426 = load i32, ptr %list_length_ptr425, align 4
  %print_list_i = alloca i32, align 4
  store i32 0, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict:                                       ; preds = %print_dispatch_non_list
  %print_dict_open = call i32 (ptr, ...) @printf(ptr @dict_open)
  %dict_len_id = fptoui double %pop_val422 to i32
  %dict_length_ptr = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id
  %dict_len = load i32, ptr %dict_length_ptr, align 4
  %print_dict_id = fptoui double %pop_val422 to i32
  %print_dict_i = alloca i32, align 4
  store i32 0, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_number:                                     ; preds = %print_dispatch_non_dict
  %print_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print, double %pop_val422)
  br label %print_after

print_after:                                      ; preds = %print_number, %print_dict_after, %print_list_after, %print_string_default, %print_false, %print_true
  %sp441 = load i32, ptr %sp, align 4
  %push_slot442 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp441
  store double 0.000000e+00, ptr %push_slot442, align 8
  %push_tag_slot443 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp441
  store i32 0, ptr %push_tag_slot443, align 4
  %sp_inc444 = add i32 %sp441, 1
  store i32 %sp_inc444, ptr %sp, align 4
  %sp445 = load i32, ptr %sp, align 4
  %sp_dec446 = sub i32 %sp445, 1
  store i32 %sp_dec446, ptr %sp, align 4
  %pop_slot447 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec446
  %pop_val448 = load double, ptr %pop_slot447, align 8
  %pop_tag_slot449 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec446
  %pop_tag450 = load i32, ptr %pop_tag_slot449, align 4
  %load_var451 = load double, ptr %grid_ptr, align 8
  %load_tag452 = load i32, ptr %grid_tag_ptr, align 4
  %sp453 = load i32, ptr %sp, align 4
  %push_slot454 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp453
  store double %load_var451, ptr %push_slot454, align 8
  %push_tag_slot455 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp453
  store i32 %load_tag452, ptr %push_tag_slot455, align 4
  %sp_inc456 = add i32 %sp453, 1
  store i32 %sp_inc456, ptr %sp, align 4
  %sp457 = load i32, ptr %sp, align 4
  %push_slot458 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp457
  store double 2.000000e+00, ptr %push_slot458, align 8
  %push_tag_slot459 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp457
  store i32 0, ptr %push_tag_slot459, align 4
  %sp_inc460 = add i32 %sp457, 1
  store i32 %sp_inc460, ptr %sp, align 4
  %sp461 = load i32, ptr %sp, align 4
  %sp_dec462 = sub i32 %sp461, 1
  store i32 %sp_dec462, ptr %sp, align 4
  %pop_slot463 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec462
  %pop_val464 = load double, ptr %pop_slot463, align 8
  %pop_tag_slot465 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec462
  %pop_tag466 = load i32, ptr %pop_tag_slot465, align 4
  %sp467 = load i32, ptr %sp, align 4
  %sp_dec468 = sub i32 %sp467, 1
  store i32 %sp_dec468, ptr %sp, align 4
  %pop_slot469 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec468
  %pop_val470 = load double, ptr %pop_slot469, align 8
  %pop_tag_slot471 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec468
  %pop_tag472 = load i32, ptr %pop_tag_slot471, align 4
  %subscr_index473 = fptoui double %pop_val464 to i32
  %list_load_id474 = fptoui double %pop_val470 to i32
  %list_value_base_slot475 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id474
  %list_value_base476 = load ptr, ptr %list_value_base_slot475, align 8
  %list_value_ptr477 = getelementptr inbounds double, ptr %list_value_base476, i32 %subscr_index473
  %list_tag_base_slot478 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id474
  %list_tag_base479 = load ptr, ptr %list_tag_base_slot478, align 8
  %list_tag_ptr480 = getelementptr inbounds i32, ptr %list_tag_base479, i32 %subscr_index473
  %list_value481 = load double, ptr %list_value_ptr477, align 8
  %list_tag482 = load i32, ptr %list_tag_ptr480, align 4
  %sp483 = load i32, ptr %sp, align 4
  %push_slot484 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp483
  store double %list_value481, ptr %push_slot484, align 8
  %push_tag_slot485 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp483
  store i32 %list_tag482, ptr %push_tag_slot485, align 4
  %sp_inc486 = add i32 %sp483, 1
  store i32 %sp_inc486, ptr %sp, align 4
  %sp487 = load i32, ptr %sp, align 4
  %push_slot488 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp487
  store double 0.000000e+00, ptr %push_slot488, align 8
  %push_tag_slot489 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp487
  store i32 0, ptr %push_tag_slot489, align 4
  %sp_inc490 = add i32 %sp487, 1
  store i32 %sp_inc490, ptr %sp, align 4
  %sp491 = load i32, ptr %sp, align 4
  %sp_dec492 = sub i32 %sp491, 1
  store i32 %sp_dec492, ptr %sp, align 4
  %pop_slot493 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec492
  %pop_val494 = load double, ptr %pop_slot493, align 8
  %pop_tag_slot495 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec492
  %pop_tag496 = load i32, ptr %pop_tag_slot495, align 4
  %sp497 = load i32, ptr %sp, align 4
  %sp_dec498 = sub i32 %sp497, 1
  store i32 %sp_dec498, ptr %sp, align 4
  %pop_slot499 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec498
  %pop_val500 = load double, ptr %pop_slot499, align 8
  %pop_tag_slot501 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec498
  %pop_tag502 = load i32, ptr %pop_tag_slot501, align 4
  %subscr_index503 = fptoui double %pop_val494 to i32
  %list_load_id504 = fptoui double %pop_val500 to i32
  %list_value_base_slot505 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id504
  %list_value_base506 = load ptr, ptr %list_value_base_slot505, align 8
  %list_value_ptr507 = getelementptr inbounds double, ptr %list_value_base506, i32 %subscr_index503
  %list_tag_base_slot508 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id504
  %list_tag_base509 = load ptr, ptr %list_tag_base_slot508, align 8
  %list_tag_ptr510 = getelementptr inbounds i32, ptr %list_tag_base509, i32 %subscr_index503
  %list_value511 = load double, ptr %list_value_ptr507, align 8
  %list_tag512 = load i32, ptr %list_tag_ptr510, align 4
  %sp513 = load i32, ptr %sp, align 4
  %push_slot514 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp513
  store double %list_value511, ptr %push_slot514, align 8
  %push_tag_slot515 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp513
  store i32 %list_tag512, ptr %push_tag_slot515, align 4
  %sp_inc516 = add i32 %sp513, 1
  store i32 %sp_inc516, ptr %sp, align 4
  %sp517 = load i32, ptr %sp, align 4
  %sp_dec518 = sub i32 %sp517, 1
  store i32 %sp_dec518, ptr %sp, align 4
  %pop_slot519 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec518
  %pop_val520 = load double, ptr %pop_slot519, align 8
  %pop_tag_slot521 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec518
  %pop_tag522 = load i32, ptr %pop_tag_slot521, align 4
  %is_bool529 = icmp eq i32 %pop_tag522, 1
  br i1 %is_bool529, label %print_bool523, label %print_dispatch_non_bool530

print_dispatch_non_bool:                          ; preds = %list_grow_after328
  %is_list = icmp eq i32 %pop_tag424, 5
  br i1 %is_list, label %print_list, label %print_dispatch_non_list

print_dispatch_non_list:                          ; preds = %print_dispatch_non_bool
  %is_dict = icmp eq i32 %pop_tag424, 6
  br i1 %is_dict, label %print_dict, label %print_dispatch_non_dict

print_dispatch_non_dict:                          ; preds = %print_dispatch_non_list
  %is_string = icmp eq i32 %pop_tag424, 4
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
  %print_list_keep_going = icmp ult i32 %print_list_index, %list_len426
  br i1 %print_list_keep_going, label %print_list_body, label %print_list_after

print_list_body:                                  ; preds = %print_list_cond
  %print_list_index427 = load i32, ptr %print_list_i, align 4
  %print_list_is_first = icmp eq i32 %print_list_index427, 0
  br i1 %print_list_is_first, label %print_list_value, label %print_list_comma

print_list_after:                                 ; preds = %print_list_cond
  %print_list_close = call i32 (ptr, ...) @printf(ptr @list_close)
  br label %print_after

print_list_comma:                                 ; preds = %print_list_body
  %print_list_comma_call = call i32 (ptr, ...) @printf(ptr @list_comma)
  br label %print_list_value

print_list_value:                                 ; preds = %print_list_comma, %print_list_body
  %list_load_id428 = fptoui double %pop_val422 to i32
  %list_value_base_slot429 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id428
  %list_value_base430 = load ptr, ptr %list_value_base_slot429, align 8
  %list_value_ptr431 = getelementptr inbounds double, ptr %list_value_base430, i32 %print_list_index427
  %list_tag_base_slot432 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id428
  %list_tag_base433 = load ptr, ptr %list_tag_base_slot432, align 8
  %list_tag_ptr434 = getelementptr inbounds i32, ptr %list_tag_base433, i32 %print_list_index427
  %list_value435 = load double, ptr %list_value_ptr431, align 8
  %list_tag436 = load i32, ptr %list_tag_ptr434, align 4
  %print_inline_number_call = call i32 (ptr, ...) @printf(ptr @fmt_print_inline, double %list_value435)
  %print_list_current = load i32, ptr %print_list_i, align 4
  %print_list_next = add i32 %print_list_current, 1
  store i32 %print_list_next, ptr %print_list_i, align 4
  br label %print_list_cond

print_dict_cond:                                  ; preds = %print_dict_value, %print_dict
  %print_dict_index = load i32, ptr %print_dict_i, align 4
  %print_dict_keep_going = icmp ult i32 %print_dict_index, %dict_len
  br i1 %print_dict_keep_going, label %print_dict_body, label %print_dict_after

print_dict_body:                                  ; preds = %print_dict_cond
  %print_dict_index437 = load i32, ptr %print_dict_i, align 4
  %print_dict_is_first = icmp eq i32 %print_dict_index437, 0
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
  %dict_key_value_ptr = getelementptr inbounds double, ptr %dict_key_values_base, i32 %print_dict_index437
  %print_dict_key = load double, ptr %dict_key_value_ptr, align 8
  %dict_key_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id
  %dict_key_tags_base = load ptr, ptr %dict_key_tags_slot, align 8
  %dict_key_tag_ptr = getelementptr inbounds i32, ptr %dict_key_tags_base, i32 %print_dict_index437
  %print_dict_key_tag = load i32, ptr %dict_key_tag_ptr, align 4
  %dict_values_slot = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id
  %dict_values_base = load ptr, ptr %dict_values_slot, align 8
  %dict_value_ptr = getelementptr inbounds double, ptr %dict_values_base, i32 %print_dict_index437
  %print_dict_value438 = load double, ptr %dict_value_ptr, align 8
  %dict_value_tags_slot = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id
  %dict_value_tags_base = load ptr, ptr %dict_value_tags_slot, align 8
  %dict_value_tag_ptr = getelementptr inbounds i32, ptr %dict_value_tags_base, i32 %print_dict_index437
  %print_dict_value_tag = load i32, ptr %dict_value_tag_ptr, align 4
  %print_inline_number_call439 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.1, double %print_dict_key)
  %print_dict_colon = call i32 (ptr, ...) @printf(ptr @dict_colon)
  %print_inline_number_call440 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.2, double %print_dict_value438)
  %print_dict_current = load i32, ptr %print_dict_i, align 4
  %print_dict_next = add i32 %print_dict_current, 1
  store i32 %print_dict_next, ptr %print_dict_i, align 4
  br label %print_dict_cond

print_bool523:                                    ; preds = %print_after
  %bool_true536 = fcmp one double %pop_val520, 0.000000e+00
  br i1 %bool_true536, label %print_true537, label %print_false538

print_string524:                                  ; preds = %print_dispatch_non_dict534
  %string_id541 = fptoui double %pop_val520 to i32
  switch i32 %string_id541, label %print_string_default542 [
  ]

print_list525:                                    ; preds = %print_dispatch_non_bool530
  %print_list_open543 = call i32 (ptr, ...) @printf(ptr @list_open.5)
  %list_len_id544 = fptoui double %pop_val520 to i32
  %list_length_ptr545 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id544
  %list_len546 = load i32, ptr %list_length_ptr545, align 4
  %print_list_i547 = alloca i32, align 4
  store i32 0, ptr %print_list_i547, align 4
  br label %print_list_cond548

print_dict526:                                    ; preds = %print_dispatch_non_list532
  %print_dict_open571 = call i32 (ptr, ...) @printf(ptr @dict_open.9)
  %dict_len_id572 = fptoui double %pop_val520 to i32
  %dict_length_ptr573 = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id572
  %dict_len574 = load i32, ptr %dict_length_ptr573, align 4
  %print_dict_id575 = fptoui double %pop_val520 to i32
  %print_dict_i576 = alloca i32, align 4
  store i32 0, ptr %print_dict_i576, align 4
  br label %print_dict_cond577

print_number527:                                  ; preds = %print_dispatch_non_dict534
  %print_number_call609 = call i32 (ptr, ...) @printf(ptr @fmt_print.15, double %pop_val520)
  br label %print_after528

print_after528:                                   ; preds = %print_number527, %print_dict_after579, %print_list_after550, %print_string_default542, %print_false538, %print_true537
  %sp610 = load i32, ptr %sp, align 4
  %push_slot611 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp610
  store double 0.000000e+00, ptr %push_slot611, align 8
  %push_tag_slot612 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp610
  store i32 0, ptr %push_tag_slot612, align 4
  %sp_inc613 = add i32 %sp610, 1
  store i32 %sp_inc613, ptr %sp, align 4
  %sp614 = load i32, ptr %sp, align 4
  %sp_dec615 = sub i32 %sp614, 1
  store i32 %sp_dec615, ptr %sp, align 4
  %pop_slot616 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec615
  %pop_val617 = load double, ptr %pop_slot616, align 8
  %pop_tag_slot618 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec615
  %pop_tag619 = load i32, ptr %pop_tag_slot618, align 4
  %list_id620 = load i32, ptr %next_list_id, align 4
  %next_list_id621 = add i32 %list_id620, 1
  store i32 %next_list_id621, ptr %next_list_id, align 4
  %list_length_ptr622 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_id620
  store i32 0, ptr %list_length_ptr622, align 4
  %list_capacity_ptr623 = getelementptr inbounds [16 x i32], ptr %list_capacities, i32 0, i32 %list_id620
  store i32 8, ptr %list_capacity_ptr623, align 4
  %list_values_alloc624 = call ptr @malloc(i32 64)
  %list_tags_alloc625 = call ptr @malloc(i32 32)
  %list_value_base_slot626 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_id620
  %list_tag_base_slot627 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_id620
  store ptr %list_values_alloc624, ptr %list_value_base_slot626, align 8
  store ptr %list_tags_alloc625, ptr %list_tag_base_slot627, align 8
  %list_id_f64628 = uitofp i32 %list_id620 to double
  %sp629 = load i32, ptr %sp, align 4
  %push_slot630 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp629
  store double %list_id_f64628, ptr %push_slot630, align 8
  %push_tag_slot631 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp629
  store i32 5, ptr %push_tag_slot631, align 4
  %sp_inc632 = add i32 %sp629, 1
  store i32 %sp_inc632, ptr %sp, align 4
  %sp633 = load i32, ptr %sp, align 4
  %sp_dec634 = sub i32 %sp633, 1
  store i32 %sp_dec634, ptr %sp, align 4
  %pop_slot635 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec634
  %pop_val636 = load double, ptr %pop_slot635, align 8
  %pop_tag_slot637 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec634
  %pop_tag638 = load i32, ptr %pop_tag_slot637, align 4
  store double %pop_val636, ptr %row_sums_ptr, align 8
  store i32 %pop_tag638, ptr %row_sums_tag_ptr, align 4
  %load_var639 = load double, ptr %grid_ptr, align 8
  %load_tag640 = load i32, ptr %grid_tag_ptr, align 4
  %sp641 = load i32, ptr %sp, align 4
  %push_slot642 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp641
  store double %load_var639, ptr %push_slot642, align 8
  %push_tag_slot643 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp641
  store i32 %load_tag640, ptr %push_tag_slot643, align 4
  %sp_inc644 = add i32 %sp641, 1
  store i32 %sp_inc644, ptr %sp, align 4
  %sp645 = load i32, ptr %sp, align 4
  %sp_dec646 = sub i32 %sp645, 1
  store i32 %sp_dec646, ptr %sp, align 4
  %pop_slot647 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec646
  %pop_val648 = load double, ptr %pop_slot647, align 8
  %pop_tag_slot649 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec646
  %pop_tag650 = load i32, ptr %pop_tag_slot649, align 4
  %iter88_current = alloca double, align 8
  %iter88_end = alloca double, align 8
  store double 0.000000e+00, ptr %iter88_current, align 8
  %list_len_id651 = fptoui double %pop_val648 to i32
  %list_length_ptr652 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id651
  %list_len653 = load i32, ptr %list_length_ptr652, align 4
  %list_iter_len_f64 = uitofp i32 %list_len653 to double
  %iterable_is_list = icmp eq i32 %pop_tag650, 5
  %iter_end_value = select i1 %iterable_is_list, double %list_iter_len_f64, double %pop_val648
  store double %iter_end_value, ptr %iter88_end, align 8
  %sp654 = load i32, ptr %sp, align 4
  %push_slot655 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp654
  store double %pop_val648, ptr %push_slot655, align 8
  %push_tag_slot656 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp654
  store i32 %pop_tag650, ptr %push_tag_slot656, align 4
  %sp_inc657 = add i32 %sp654, 1
  store i32 %sp_inc657, ptr %sp, align 4
  br label %b88

print_dispatch_non_bool530:                       ; preds = %print_after
  %is_list531 = icmp eq i32 %pop_tag522, 5
  br i1 %is_list531, label %print_list525, label %print_dispatch_non_list532

print_dispatch_non_list532:                       ; preds = %print_dispatch_non_bool530
  %is_dict533 = icmp eq i32 %pop_tag522, 6
  br i1 %is_dict533, label %print_dict526, label %print_dispatch_non_dict534

print_dispatch_non_dict534:                       ; preds = %print_dispatch_non_list532
  %is_string535 = icmp eq i32 %pop_tag522, 4
  br i1 %is_string535, label %print_string524, label %print_number527

print_true537:                                    ; preds = %print_bool523
  %print_true_call539 = call i32 (ptr, ...) @printf(ptr @true_text.3)
  br label %print_after528

print_false538:                                   ; preds = %print_bool523
  %print_false_call540 = call i32 (ptr, ...) @printf(ptr @false_text.4)
  br label %print_after528

print_string_default542:                          ; preds = %print_string524
  br label %print_after528

print_list_cond548:                               ; preds = %print_list_value556, %print_list525
  %print_list_index551 = load i32, ptr %print_list_i547, align 4
  %print_list_keep_going552 = icmp ult i32 %print_list_index551, %list_len546
  br i1 %print_list_keep_going552, label %print_list_body549, label %print_list_after550

print_list_body549:                               ; preds = %print_list_cond548
  %print_list_index553 = load i32, ptr %print_list_i547, align 4
  %print_list_is_first554 = icmp eq i32 %print_list_index553, 0
  br i1 %print_list_is_first554, label %print_list_value556, label %print_list_comma555

print_list_after550:                              ; preds = %print_list_cond548
  %print_list_close570 = call i32 (ptr, ...) @printf(ptr @list_close.8)
  br label %print_after528

print_list_comma555:                              ; preds = %print_list_body549
  %print_list_comma_call557 = call i32 (ptr, ...) @printf(ptr @list_comma.6)
  br label %print_list_value556

print_list_value556:                              ; preds = %print_list_comma555, %print_list_body549
  %list_load_id558 = fptoui double %pop_val520 to i32
  %list_value_base_slot559 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id558
  %list_value_base560 = load ptr, ptr %list_value_base_slot559, align 8
  %list_value_ptr561 = getelementptr inbounds double, ptr %list_value_base560, i32 %print_list_index553
  %list_tag_base_slot562 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id558
  %list_tag_base563 = load ptr, ptr %list_tag_base_slot562, align 8
  %list_tag_ptr564 = getelementptr inbounds i32, ptr %list_tag_base563, i32 %print_list_index553
  %list_value565 = load double, ptr %list_value_ptr561, align 8
  %list_tag566 = load i32, ptr %list_tag_ptr564, align 4
  %print_inline_number_call567 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.7, double %list_value565)
  %print_list_current568 = load i32, ptr %print_list_i547, align 4
  %print_list_next569 = add i32 %print_list_current568, 1
  store i32 %print_list_next569, ptr %print_list_i547, align 4
  br label %print_list_cond548

print_dict_cond577:                               ; preds = %print_dict_value585, %print_dict526
  %print_dict_index580 = load i32, ptr %print_dict_i576, align 4
  %print_dict_keep_going581 = icmp ult i32 %print_dict_index580, %dict_len574
  br i1 %print_dict_keep_going581, label %print_dict_body578, label %print_dict_after579

print_dict_body578:                               ; preds = %print_dict_cond577
  %print_dict_index582 = load i32, ptr %print_dict_i576, align 4
  %print_dict_is_first583 = icmp eq i32 %print_dict_index582, 0
  br i1 %print_dict_is_first583, label %print_dict_value585, label %print_dict_comma584

print_dict_after579:                              ; preds = %print_dict_cond577
  %print_dict_close608 = call i32 (ptr, ...) @printf(ptr @dict_close.14)
  br label %print_after528

print_dict_comma584:                              ; preds = %print_dict_body578
  %print_dict_comma_call586 = call i32 (ptr, ...) @printf(ptr @dict_comma.10)
  br label %print_dict_value585

print_dict_value585:                              ; preds = %print_dict_comma584, %print_dict_body578
  %dict_key_values_slot587 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %print_dict_id575
  %dict_key_values_base588 = load ptr, ptr %dict_key_values_slot587, align 8
  %dict_key_value_ptr589 = getelementptr inbounds double, ptr %dict_key_values_base588, i32 %print_dict_index582
  %print_dict_key590 = load double, ptr %dict_key_value_ptr589, align 8
  %dict_key_tags_slot591 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id575
  %dict_key_tags_base592 = load ptr, ptr %dict_key_tags_slot591, align 8
  %dict_key_tag_ptr593 = getelementptr inbounds i32, ptr %dict_key_tags_base592, i32 %print_dict_index582
  %print_dict_key_tag594 = load i32, ptr %dict_key_tag_ptr593, align 4
  %dict_values_slot595 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id575
  %dict_values_base596 = load ptr, ptr %dict_values_slot595, align 8
  %dict_value_ptr597 = getelementptr inbounds double, ptr %dict_values_base596, i32 %print_dict_index582
  %print_dict_value598 = load double, ptr %dict_value_ptr597, align 8
  %dict_value_tags_slot599 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id575
  %dict_value_tags_base600 = load ptr, ptr %dict_value_tags_slot599, align 8
  %dict_value_tag_ptr601 = getelementptr inbounds i32, ptr %dict_value_tags_base600, i32 %print_dict_index582
  %print_dict_value_tag602 = load i32, ptr %dict_value_tag_ptr601, align 4
  %print_inline_number_call603 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.11, double %print_dict_key590)
  %print_dict_colon604 = call i32 (ptr, ...) @printf(ptr @dict_colon.12)
  %print_inline_number_call605 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.13, double %print_dict_value598)
  %print_dict_current606 = load i32, ptr %print_dict_i576, align 4
  %print_dict_next607 = add i32 %print_dict_current606, 1
  store i32 %print_dict_next607, ptr %print_dict_i576, align 4
  br label %print_dict_cond577

for88_yield:                                      ; preds = %b88
  %iter_next = fadd double %iter_current, 1.000000e+00
  store double %iter_next, ptr %iter88_current, align 8
  %sp664 = load i32, ptr %sp, align 4
  %push_slot665 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp664
  store double %pop_val661, ptr %push_slot665, align 8
  %push_tag_slot666 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp664
  store i32 %pop_tag663, ptr %push_tag_slot666, align 4
  %sp_inc667 = add i32 %sp664, 1
  store i32 %sp_inc667, ptr %sp, align 4
  %iter_item_value = alloca double, align 8
  %iter_item_tag = alloca i32, align 4
  %iter_marker_is_list = icmp eq i32 %pop_tag663, 5
  br i1 %iter_marker_is_list, label %iter_yield_list, label %iter_yield_range

iter_yield_list:                                  ; preds = %for88_yield
  %list_iter_index = fptoui double %iter_current to i32
  %list_load_id668 = fptoui double %pop_val661 to i32
  %list_value_base_slot669 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id668
  %list_value_base670 = load ptr, ptr %list_value_base_slot669, align 8
  %list_value_ptr671 = getelementptr inbounds double, ptr %list_value_base670, i32 %list_iter_index
  %list_tag_base_slot672 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id668
  %list_tag_base673 = load ptr, ptr %list_tag_base_slot672, align 8
  %list_tag_ptr674 = getelementptr inbounds i32, ptr %list_tag_base673, i32 %list_iter_index
  %list_value675 = load double, ptr %list_value_ptr671, align 8
  %list_tag676 = load i32, ptr %list_tag_ptr674, align 4
  store double %list_value675, ptr %iter_item_value, align 8
  store i32 %list_tag676, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_range:                                 ; preds = %for88_yield
  store double %iter_current, ptr %iter_item_value, align 8
  store i32 0, ptr %iter_item_tag, align 4
  br label %iter_yield_after

iter_yield_after:                                 ; preds = %iter_yield_range, %iter_yield_list
  %iter_item_value_load = load double, ptr %iter_item_value, align 8
  %iter_item_tag_load = load i32, ptr %iter_item_tag, align 4
  %sp677 = load i32, ptr %sp, align 4
  %push_slot678 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp677
  store double %iter_item_value_load, ptr %push_slot678, align 8
  %push_tag_slot679 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp677
  store i32 %iter_item_tag_load, ptr %push_tag_slot679, align 4
  %sp_inc680 = add i32 %sp677, 1
  store i32 %sp_inc680, ptr %sp, align 4
  br label %b92

list_grow810:                                     ; preds = %b92
  %list_capacity_doubled812 = mul i32 %list_capacity808, 2
  %list_required_capacity813 = add i32 %list_len805, 1
  %list_doubled_enough814 = icmp uge i32 %list_capacity_doubled812, %list_required_capacity813
  %list_new_capacity815 = select i1 %list_doubled_enough814, i32 %list_capacity_doubled812, i32 %list_required_capacity813
  %list_value_bytes816 = mul i32 %list_new_capacity815, 8
  %list_tag_bytes817 = mul i32 %list_new_capacity815, 4
  %list_value_base_slot818 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %capacity_list_id806
  %list_tag_base_slot819 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %capacity_list_id806
  %old_list_values820 = load ptr, ptr %list_value_base_slot818, align 8
  %old_list_tags821 = load ptr, ptr %list_tag_base_slot819, align 8
  %new_list_values822 = call ptr @realloc(ptr %old_list_values820, i32 %list_value_bytes816)
  %new_list_tags823 = call ptr @realloc(ptr %old_list_tags821, i32 %list_tag_bytes817)
  store ptr %new_list_values822, ptr %list_value_base_slot818, align 8
  store ptr %new_list_tags823, ptr %list_tag_base_slot819, align 8
  store i32 %list_new_capacity815, ptr %list_capacity_ptr807, align 4
  br label %list_grow_after811

list_grow_after811:                               ; preds = %list_grow810, %b92
  %list_store_id824 = fptoui double %pop_val800 to i32
  %list_value_base_slot825 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_store_id824
  %list_value_base826 = load ptr, ptr %list_value_base_slot825, align 8
  %list_value_ptr827 = getelementptr inbounds double, ptr %list_value_base826, i32 %list_len805
  %list_tag_base_slot828 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_store_id824
  %list_tag_base829 = load ptr, ptr %list_tag_base_slot828, align 8
  %list_tag_ptr830 = getelementptr inbounds i32, ptr %list_tag_base829, i32 %list_len805
  store double %pop_val794, ptr %list_value_ptr827, align 8
  store i32 %pop_tag796, ptr %list_tag_ptr830, align 4
  %list_len_inc831 = add i32 %list_len805, 1
  store i32 %list_len_inc831, ptr %list_length_ptr804, align 4
  %sp832 = load i32, ptr %sp, align 4
  %push_slot833 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp832
  store double 0.000000e+00, ptr %push_slot833, align 8
  %push_tag_slot834 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp832
  store i32 0, ptr %push_tag_slot834, align 4
  %sp_inc835 = add i32 %sp832, 1
  store i32 %sp_inc835, ptr %sp, align 4
  %sp836 = load i32, ptr %sp, align 4
  %sp_dec837 = sub i32 %sp836, 1
  store i32 %sp_dec837, ptr %sp, align 4
  %pop_slot838 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec837
  %pop_val839 = load double, ptr %pop_slot838, align 8
  %pop_tag_slot840 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec837
  %pop_tag841 = load i32, ptr %pop_tag_slot840, align 4
  br label %b88

for154_yield:                                     ; preds = %b154
  %iter_next873 = fadd double %iter_current870, 1.000000e+00
  store double %iter_next873, ptr %iter154_current, align 8
  %sp874 = load i32, ptr %sp, align 4
  %push_slot875 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp874
  store double %pop_val867, ptr %push_slot875, align 8
  %push_tag_slot876 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp874
  store i32 %pop_tag869, ptr %push_tag_slot876, align 4
  %sp_inc877 = add i32 %sp874, 1
  store i32 %sp_inc877, ptr %sp, align 4
  %iter_item_value881 = alloca double, align 8
  %iter_item_tag882 = alloca i32, align 4
  %iter_marker_is_list883 = icmp eq i32 %pop_tag869, 5
  br i1 %iter_marker_is_list883, label %iter_yield_list878, label %iter_yield_range879

iter_yield_list878:                               ; preds = %for154_yield
  %list_iter_index884 = fptoui double %iter_current870 to i32
  %list_load_id885 = fptoui double %pop_val867 to i32
  %list_value_base_slot886 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id885
  %list_value_base887 = load ptr, ptr %list_value_base_slot886, align 8
  %list_value_ptr888 = getelementptr inbounds double, ptr %list_value_base887, i32 %list_iter_index884
  %list_tag_base_slot889 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id885
  %list_tag_base890 = load ptr, ptr %list_tag_base_slot889, align 8
  %list_tag_ptr891 = getelementptr inbounds i32, ptr %list_tag_base890, i32 %list_iter_index884
  %list_value892 = load double, ptr %list_value_ptr888, align 8
  %list_tag893 = load i32, ptr %list_tag_ptr891, align 4
  store double %list_value892, ptr %iter_item_value881, align 8
  store i32 %list_tag893, ptr %iter_item_tag882, align 4
  br label %iter_yield_after880

iter_yield_range879:                              ; preds = %for154_yield
  store double %iter_current870, ptr %iter_item_value881, align 8
  store i32 0, ptr %iter_item_tag882, align 4
  br label %iter_yield_after880

iter_yield_after880:                              ; preds = %iter_yield_range879, %iter_yield_list878
  %iter_item_value_load894 = load double, ptr %iter_item_value881, align 8
  %iter_item_tag_load895 = load i32, ptr %iter_item_tag882, align 4
  %sp896 = load i32, ptr %sp, align 4
  %push_slot897 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp896
  store double %iter_item_value_load894, ptr %push_slot897, align 8
  %push_tag_slot898 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp896
  store i32 %iter_item_tag_load895, ptr %push_tag_slot898, align 4
  %sp_inc899 = add i32 %sp896, 1
  store i32 %sp_inc899, ptr %sp, align 4
  br label %b158

print_bool918:                                    ; preds = %b158
  %bool_true931 = fcmp one double %pop_val915, 0.000000e+00
  br i1 %bool_true931, label %print_true932, label %print_false933

print_string919:                                  ; preds = %print_dispatch_non_dict929
  %string_id936 = fptoui double %pop_val915 to i32
  switch i32 %string_id936, label %print_string_default937 [
  ]

print_list920:                                    ; preds = %print_dispatch_non_bool925
  %print_list_open938 = call i32 (ptr, ...) @printf(ptr @list_open.18)
  %list_len_id939 = fptoui double %pop_val915 to i32
  %list_length_ptr940 = getelementptr inbounds [16 x i32], ptr %list_lengths, i32 0, i32 %list_len_id939
  %list_len941 = load i32, ptr %list_length_ptr940, align 4
  %print_list_i942 = alloca i32, align 4
  store i32 0, ptr %print_list_i942, align 4
  br label %print_list_cond943

print_dict921:                                    ; preds = %print_dispatch_non_list927
  %print_dict_open966 = call i32 (ptr, ...) @printf(ptr @dict_open.22)
  %dict_len_id967 = fptoui double %pop_val915 to i32
  %dict_length_ptr968 = getelementptr inbounds [16 x i32], ptr %dict_lengths, i32 0, i32 %dict_len_id967
  %dict_len969 = load i32, ptr %dict_length_ptr968, align 4
  %print_dict_id970 = fptoui double %pop_val915 to i32
  %print_dict_i971 = alloca i32, align 4
  store i32 0, ptr %print_dict_i971, align 4
  br label %print_dict_cond972

print_number922:                                  ; preds = %print_dispatch_non_dict929
  %print_number_call1004 = call i32 (ptr, ...) @printf(ptr @fmt_print.28, double %pop_val915)
  br label %print_after923

print_after923:                                   ; preds = %print_number922, %print_dict_after974, %print_list_after945, %print_string_default937, %print_false933, %print_true932
  %sp1005 = load i32, ptr %sp, align 4
  %push_slot1006 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp1005
  store double 0.000000e+00, ptr %push_slot1006, align 8
  %push_tag_slot1007 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp1005
  store i32 0, ptr %push_tag_slot1007, align 4
  %sp_inc1008 = add i32 %sp1005, 1
  store i32 %sp_inc1008, ptr %sp, align 4
  %sp1009 = load i32, ptr %sp, align 4
  %sp_dec1010 = sub i32 %sp1009, 1
  store i32 %sp_dec1010, ptr %sp, align 4
  %pop_slot1011 = getelementptr inbounds [1024 x double], ptr %stack, i32 0, i32 %sp_dec1010
  %pop_val1012 = load double, ptr %pop_slot1011, align 8
  %pop_tag_slot1013 = getelementptr inbounds [1024 x i32], ptr %stack_tags, i32 0, i32 %sp_dec1010
  %pop_tag1014 = load i32, ptr %pop_tag_slot1013, align 4
  br label %b154

print_dispatch_non_bool925:                       ; preds = %b158
  %is_list926 = icmp eq i32 %pop_tag917, 5
  br i1 %is_list926, label %print_list920, label %print_dispatch_non_list927

print_dispatch_non_list927:                       ; preds = %print_dispatch_non_bool925
  %is_dict928 = icmp eq i32 %pop_tag917, 6
  br i1 %is_dict928, label %print_dict921, label %print_dispatch_non_dict929

print_dispatch_non_dict929:                       ; preds = %print_dispatch_non_list927
  %is_string930 = icmp eq i32 %pop_tag917, 4
  br i1 %is_string930, label %print_string919, label %print_number922

print_true932:                                    ; preds = %print_bool918
  %print_true_call934 = call i32 (ptr, ...) @printf(ptr @true_text.16)
  br label %print_after923

print_false933:                                   ; preds = %print_bool918
  %print_false_call935 = call i32 (ptr, ...) @printf(ptr @false_text.17)
  br label %print_after923

print_string_default937:                          ; preds = %print_string919
  br label %print_after923

print_list_cond943:                               ; preds = %print_list_value951, %print_list920
  %print_list_index946 = load i32, ptr %print_list_i942, align 4
  %print_list_keep_going947 = icmp ult i32 %print_list_index946, %list_len941
  br i1 %print_list_keep_going947, label %print_list_body944, label %print_list_after945

print_list_body944:                               ; preds = %print_list_cond943
  %print_list_index948 = load i32, ptr %print_list_i942, align 4
  %print_list_is_first949 = icmp eq i32 %print_list_index948, 0
  br i1 %print_list_is_first949, label %print_list_value951, label %print_list_comma950

print_list_after945:                              ; preds = %print_list_cond943
  %print_list_close965 = call i32 (ptr, ...) @printf(ptr @list_close.21)
  br label %print_after923

print_list_comma950:                              ; preds = %print_list_body944
  %print_list_comma_call952 = call i32 (ptr, ...) @printf(ptr @list_comma.19)
  br label %print_list_value951

print_list_value951:                              ; preds = %print_list_comma950, %print_list_body944
  %list_load_id953 = fptoui double %pop_val915 to i32
  %list_value_base_slot954 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_load_id953
  %list_value_base955 = load ptr, ptr %list_value_base_slot954, align 8
  %list_value_ptr956 = getelementptr inbounds double, ptr %list_value_base955, i32 %print_list_index948
  %list_tag_base_slot957 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_load_id953
  %list_tag_base958 = load ptr, ptr %list_tag_base_slot957, align 8
  %list_tag_ptr959 = getelementptr inbounds i32, ptr %list_tag_base958, i32 %print_list_index948
  %list_value960 = load double, ptr %list_value_ptr956, align 8
  %list_tag961 = load i32, ptr %list_tag_ptr959, align 4
  %print_inline_number_call962 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.20, double %list_value960)
  %print_list_current963 = load i32, ptr %print_list_i942, align 4
  %print_list_next964 = add i32 %print_list_current963, 1
  store i32 %print_list_next964, ptr %print_list_i942, align 4
  br label %print_list_cond943

print_dict_cond972:                               ; preds = %print_dict_value980, %print_dict921
  %print_dict_index975 = load i32, ptr %print_dict_i971, align 4
  %print_dict_keep_going976 = icmp ult i32 %print_dict_index975, %dict_len969
  br i1 %print_dict_keep_going976, label %print_dict_body973, label %print_dict_after974

print_dict_body973:                               ; preds = %print_dict_cond972
  %print_dict_index977 = load i32, ptr %print_dict_i971, align 4
  %print_dict_is_first978 = icmp eq i32 %print_dict_index977, 0
  br i1 %print_dict_is_first978, label %print_dict_value980, label %print_dict_comma979

print_dict_after974:                              ; preds = %print_dict_cond972
  %print_dict_close1003 = call i32 (ptr, ...) @printf(ptr @dict_close.27)
  br label %print_after923

print_dict_comma979:                              ; preds = %print_dict_body973
  %print_dict_comma_call981 = call i32 (ptr, ...) @printf(ptr @dict_comma.23)
  br label %print_dict_value980

print_dict_value980:                              ; preds = %print_dict_comma979, %print_dict_body973
  %dict_key_values_slot982 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %print_dict_id970
  %dict_key_values_base983 = load ptr, ptr %dict_key_values_slot982, align 8
  %dict_key_value_ptr984 = getelementptr inbounds double, ptr %dict_key_values_base983, i32 %print_dict_index977
  %print_dict_key985 = load double, ptr %dict_key_value_ptr984, align 8
  %dict_key_tags_slot986 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %print_dict_id970
  %dict_key_tags_base987 = load ptr, ptr %dict_key_tags_slot986, align 8
  %dict_key_tag_ptr988 = getelementptr inbounds i32, ptr %dict_key_tags_base987, i32 %print_dict_index977
  %print_dict_key_tag989 = load i32, ptr %dict_key_tag_ptr988, align 4
  %dict_values_slot990 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %print_dict_id970
  %dict_values_base991 = load ptr, ptr %dict_values_slot990, align 8
  %dict_value_ptr992 = getelementptr inbounds double, ptr %dict_values_base991, i32 %print_dict_index977
  %print_dict_value993 = load double, ptr %dict_value_ptr992, align 8
  %dict_value_tags_slot994 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %print_dict_id970
  %dict_value_tags_base995 = load ptr, ptr %dict_value_tags_slot994, align 8
  %dict_value_tag_ptr996 = getelementptr inbounds i32, ptr %dict_value_tags_base995, i32 %print_dict_index977
  %print_dict_value_tag997 = load i32, ptr %dict_value_tag_ptr996, align 4
  %print_inline_number_call998 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.24, double %print_dict_key985)
  %print_dict_colon999 = call i32 (ptr, ...) @printf(ptr @dict_colon.25)
  %print_inline_number_call1000 = call i32 (ptr, ...) @printf(ptr @fmt_print_inline.26, double %print_dict_value993)
  %print_dict_current1001 = load i32, ptr %print_dict_i971, align 4
  %print_dict_next1002 = add i32 %print_dict_current1001, 1
  store i32 %print_dict_next1002, ptr %print_dict_i971, align 4
  br label %print_dict_cond972

list_free_cond:                                   ; preds = %list_free_body, %b178
  %list_free_index = load i32, ptr %list_free_i, align 4
  %list_free_keep_going = icmp ult i32 %list_free_index, %list_free_count
  br i1 %list_free_keep_going, label %list_free_body, label %list_free_after

list_free_body:                                   ; preds = %list_free_cond
  %list_free_index1015 = load i32, ptr %list_free_i, align 4
  %list_value_base_slot1016 = getelementptr inbounds [16 x ptr], ptr %list_value_ptrs, i32 0, i32 %list_free_index1015
  %list_value_base1017 = load ptr, ptr %list_value_base_slot1016, align 8
  %list_tag_base_slot1018 = getelementptr inbounds [16 x ptr], ptr %list_tag_ptrs, i32 0, i32 %list_free_index1015
  %list_tag_base1019 = load ptr, ptr %list_tag_base_slot1018, align 8
  call void @free(ptr %list_value_base1017)
  call void @free(ptr %list_tag_base1019)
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
  %dict_free_index1020 = load i32, ptr %dict_free_i, align 4
  %dict_key_values_slot1021 = getelementptr inbounds [16 x ptr], ptr %dict_key_values, i32 0, i32 %dict_free_index1020
  %dict_key_values_base1022 = load ptr, ptr %dict_key_values_slot1021, align 8
  %dict_key_tags_slot1023 = getelementptr inbounds [16 x ptr], ptr %dict_key_tags, i32 0, i32 %dict_free_index1020
  %dict_key_tags_base1024 = load ptr, ptr %dict_key_tags_slot1023, align 8
  %dict_values_slot1025 = getelementptr inbounds [16 x ptr], ptr %dict_values, i32 0, i32 %dict_free_index1020
  %dict_values_base1026 = load ptr, ptr %dict_values_slot1025, align 8
  %dict_value_tags_slot1027 = getelementptr inbounds [16 x ptr], ptr %dict_value_tags, i32 0, i32 %dict_free_index1020
  %dict_value_tags_base1028 = load ptr, ptr %dict_value_tags_slot1027, align 8
  call void @free(ptr %dict_key_values_base1022)
  call void @free(ptr %dict_key_tags_base1024)
  call void @free(ptr %dict_values_base1026)
  call void @free(ptr %dict_value_tags_base1028)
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
