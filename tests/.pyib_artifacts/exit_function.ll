; ModuleID = 'pyib'
source_filename = "pyib"

@str.8 = private unnamed_addr constant [7 x i8] c"before\00", align 1

declare void @exit(i32) local_unnamed_addr

; Function Attrs: noreturn
define noundef i32 @main() local_unnamed_addr #0 {
entry:
  %puts53.i = tail call i32 @puts(ptr nonnull dereferenceable(1) @str.8)
  tail call void @exit(i32 0)
  unreachable
}

; Function Attrs: nofree nounwind
declare noundef i32 @puts(ptr nocapture noundef readonly) local_unnamed_addr #1

attributes #0 = { noreturn }
attributes #1 = { nofree nounwind }
