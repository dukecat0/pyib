; ModuleID = 'pyib'
source_filename = "pyib"

@str.74 = private unnamed_addr constant [45 x i8] c"Python is my favourite programming language.\00", align 1
@str.80 = private unnamed_addr constant [17 x i8] c"I code in Python\00", align 1
@str.87 = private unnamed_addr constant [30 x i8] c"Python is very easy to learn.\00", align 1
@str.93 = private unnamed_addr constant [40 x i8] c"I like the Python programming language.\00", align 1

; Function Attrs: nofree nounwind
define noundef i32 @main() local_unnamed_addr #0 {
entry:
  %puts528.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.74)
  %puts534.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.80)
  %puts541.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.87)
  %puts547.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.93)
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
