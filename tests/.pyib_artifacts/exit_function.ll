; ModuleID = 'pyib'
source_filename = "pyib"

@str.3 = private unnamed_addr constant [7 x i8] c"before\00", align 1

; Function Attrs: nofree
declare void @exit(i32) local_unnamed_addr #0

; Function Attrs: nofree noreturn
define noundef i32 @main() local_unnamed_addr #1 {
entry:
  %puts22.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.3)
  tail call void @exit(i32 0)
  unreachable
}

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #2

attributes #0 = { nofree }
attributes #1 = { nofree noreturn }
attributes #2 = { nofree nounwind }
