; ModuleID = 'pyib'
source_filename = "pyib"

@str_0 = private unnamed_addr constant [2 x i8] c"0\00", align 1
@str_1 = private unnamed_addr constant [2 x i8] c"1\00", align 1
@str_2 = private unnamed_addr constant [2 x i8] c"2\00", align 1
@str_3 = private unnamed_addr constant [2 x i8] c"3\00", align 1
@str_4 = private unnamed_addr constant [2 x i8] c"4\00", align 1

define i32 @main() {
entry:
  %print_str = call i32 @puts(ptr @str_0)
  %print_str1 = call i32 @puts(ptr @str_1)
  %print_str2 = call i32 @puts(ptr @str_2)
  %print_str3 = call i32 @puts(ptr @str_3)
  %print_str4 = call i32 @puts(ptr @str_4)
  %print_str5 = call i32 @puts(ptr @str_0)
  %print_str6 = call i32 @puts(ptr @str_1)
  %print_str7 = call i32 @puts(ptr @str_2)
  ret i32 0
}

declare i32 @puts(ptr)
