; ModuleID = 'pyib'
source_filename = "pyib"

@str_0 = private unnamed_addr constant [7 x i8] c"%.15g\0A\00", align 1

define i32 @main() {
entry:
  %print_f64 = call i32 (ptr, ...) @printf(ptr @str_0, double 1.350000e+01)
  ret i32 0
}

declare i32 @printf(ptr, ...)
