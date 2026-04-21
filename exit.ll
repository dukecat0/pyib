; ModuleID = 'pyib'
source_filename = "pyib"

@str_0 = private unnamed_addr constant [7 x i8] c"before\00", align 1

define i32 @main() {
entry:
  %print_str = call i32 @puts(ptr @str_0)
  ret i32 0
}

declare i32 @puts(ptr)
