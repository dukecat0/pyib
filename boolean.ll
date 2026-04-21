; ModuleID = 'pyib'
source_filename = "pyib"

@str_0 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str_1 = private unnamed_addr constant [6 x i8] c"False\00", align 1

define i32 @main() {
entry:
  %print_str = call i32 @puts(ptr @str_0)
  %print_str1 = call i32 @puts(ptr @str_1)
  ret i32 0
}

declare i32 @puts(ptr)
