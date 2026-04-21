; ModuleID = 'pyib'
source_filename = "pyib"

@str_0 = private unnamed_addr constant [6 x i8] c"%lld\0A\00", align 1

define i32 @main() {
entry:
  %print_i64 = call i32 (ptr, ...) @printf(ptr @str_0, i64 102334155)
  ret i32 0
}

declare i32 @printf(ptr, ...)
