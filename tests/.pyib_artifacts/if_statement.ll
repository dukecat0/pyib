; ModuleID = 'pyib'
source_filename = "pyib"

@str.30 = private unnamed_addr constant [17 x i8] c"a is less than b\00", align 1
@str.33 = private unnamed_addr constant [20 x i8] c"c is not equal to d\00", align 1

; Function Attrs: nofree nounwind
define noundef i32 @main() local_unnamed_addr #0 {
entry:
  %puts356.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.30)
  %puts359.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.33)
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
