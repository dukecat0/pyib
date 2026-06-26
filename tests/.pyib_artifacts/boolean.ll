; ModuleID = 'pyib'
source_filename = "pyib"

@str.18 = private unnamed_addr constant [5 x i8] c"True\00", align 1
@str.19 = private unnamed_addr constant [6 x i8] c"False\00", align 1

; Function Attrs: nofree nounwind
define noundef i32 @main() local_unnamed_addr #0 {
entry:
  %puts222.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.18)
  %puts223.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.19)
  ret i32 0
}

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #0

attributes #0 = { nofree nounwind }
