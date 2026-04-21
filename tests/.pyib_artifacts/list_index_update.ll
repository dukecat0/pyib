; ModuleID = 'pyib'
source_filename = "pyib"

@py_cmd = private unnamed_addr constant [222 x i8] c"python3 \22/mnt/c/Users/user/Desktop/Code/pyib/tests/list_index_update.py\22 || python \22/mnt/c/Users/user/Desktop/Code/pyib/tests/list_index_update.py\22 || py -3 \22/mnt/c/Users/user/Desktop/Code/pyib/tests/list_index_update.py\22\00", align 1

define i32 @main() {
entry:
  %py_status = call i32 @system(ptr @py_cmd)
  ret i32 %py_status
}

declare i32 @system(ptr)
