所修四事 —— 皆非降階之缺，乃 can_emit 較 emitter 更嚴：

1. module member 為 callable 者，當吞 PUSH_NULL 之標。 print(os.getenv("HOME")) 誤判為 indirect call：module 標壓於 PUSH_NULL 標之上，然成員若即 callable，須併吞其下之標，否則外層 CALL 取錯 callee。成員僅為值者，仍留標——彼call實為 indirect。
2. lattice 不能定之 receiver，runtime 猶知其 tag。 emit_load_attr 之尾：count/index 走 runtime tag test，餘者按名入 list／string 表。can_emit 昔僅有 tag 已定之臂，故凡 Top receiver 之 method 皆拒。今 method_kind 一函，二路共用。
3. @property 者，call也，非 attribute。 今按 class 分派而呼之，如 emit_property_load。賦值仍拒——emitter 亦然。
4. "{}".format(x) 非 pyib 之 string method，template 須為 compile-time 常數，故自有 target。can_emit 先驗 template 確為同 block 之 Const::Str，蓋此路上 emit_string_format 之錯為致命，非退路。

另：refusal 之報今帶 offset，否則「callee is a value」不可與 dis 對讀而尋。

新全走 IR
者八：imports/main、imports_package/main、inher_stubs、truthiness、string_01、strings_format。

餘阻：exception 十六、generator 六、callee 為值、UNPACK_EX/BUILD_SLICE 四、Path method二、block 參數不齊一、stack underflow 一。

下一步：exception 設計書當先於碼——見 DESIGN.md 新節，handler 需 block 參數，凡可 raise 之 call 皆成 terminator，且 130 條
table 中僅 30 條 depth 0，無淺易子集可取。

未 commit 者今六事。命之則分為數 commit。