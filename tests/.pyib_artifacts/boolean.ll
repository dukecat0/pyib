; ModuleID = 'pyib'
source_filename = "pyib"

@str.26 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str.27 = private unnamed_addr constant [6 x i8] c"False\00", align 1

; Function Attrs: nofree nounwind
define noundef i32 @main() local_unnamed_addr #0 {
entry:
  %puts244.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.26)
  %puts245.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.27)
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
