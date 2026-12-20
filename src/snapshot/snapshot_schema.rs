// The snapshot schema: instruction kinds and their field layout. `SCHEMA`
// identifies this layout in each snapshot header; change it with the layout.
use super::*;
pub const SCHEMA: &str = "6ad7b4cda7f69d6b78f07e1885f244c22cb11b336f77409236142cbeb2b913ba";
pub const INST_KINDS: usize = 57;
#[cfg(feature = "compact-ir")]
pub const INST_NAMES: [&str; INST_KINDS] = ["Const", "Bin", "Un", "Cmp", "LoadLocal", "StoreLocal", "LoadGlobal", "CheckBound", "StoreGlobal", "MakeFunction", "CallSuper", "MakeClosure", "BindClosure", "FunctionRef", "GetAttr", "SetAttr", "Construct", "ClassRef", "Subscript", "Slice", "IndexTuple", "SetSubscript", "SetSlice", "BuildSeq", "BuildConstKeyMap", "BuildMap", "BuildSet", "SetAdd", "SetUpdate", "ListExtend", "ListAppend", "MakeRange", "GetIter", "CallMethod", "CallStatic", "CallValue", "ContextExit", "CallStar", "MakeGenerator", "SetSent", "SentValue", "CallBuiltin", "FormatValue", "Import", "ModuleMember", "CallStdlib", "ImportFrom", "Catch", "ExcClass", "MakeExc", "SetCause", "Raise", "Reraise", "ExcPush", "ExcMatches", "ExcHandled", "BuildString"];
#[derive(Clone, Debug)]
pub enum FlatConst {
None,
Bool(bool),
Int(i64),
BigInt(String),
Float(f64),
Str(String),
Tuple(Vec<u32>),
CodeObject(String),
Complex(f64,f64),
}
impl Wire for FlatConst {
fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> { match self {
Self::None => { w.push(0);  },
Self::Bool(p0) => { w.push(1); p0.put(w)?; },
Self::Int(p0) => { w.push(2); p0.put(w)?; },
Self::BigInt(p0) => { w.push(3); p0.put(w)?; },
Self::Float(p0) => { w.push(4); p0.put(w)?; },
Self::Str(p0) => { w.push(5); p0.put(w)?; },
Self::Tuple(p0) => { w.push(6); p0.put(w)?; },
Self::CodeObject(p0) => { w.push(7); p0.put(w)?; },
Self::Complex(p0,p1) => { w.push(8); p0.put(w)?;p1.put(w)?; },
} Ok(()) }
fn get(r: &mut Reader) -> Result<Self, Error> { Ok(match r.byte()? {
0 => Self::None,
1 => Self::Bool(<bool as Wire>::get(r)?),
2 => Self::Int(<i64 as Wire>::get(r)?),
3 => Self::BigInt(<String as Wire>::get(r)?),
4 => Self::Float(<f64 as Wire>::get(r)?),
5 => Self::Str(<String as Wire>::get(r)?),
6 => Self::Tuple(<Vec<u32> as Wire>::get(r)?),
7 => Self::CodeObject(<String as Wire>::get(r)?),
8 => Self::Complex(<f64 as Wire>::get(r)?,<f64 as Wire>::get(r)?),
_ => return Err(Error::Tag), }) }
fn skip(r: &mut Reader) -> Result<(), Error> { match r.byte()? {
0 => {  },
1 => { <bool as Wire>::skip(r)?; },
2 => { <i64 as Wire>::skip(r)?; },
3 => { <String as Wire>::skip(r)?; },
4 => { <f64 as Wire>::skip(r)?; },
5 => { <String as Wire>::skip(r)?; },
6 => { <Vec<u32> as Wire>::skip(r)?; },
7 => { <String as Wire>::skip(r)?; },
8 => { <f64 as Wire>::skip(r)?;<f64 as Wire>::skip(r)?; },
_ => return Err(Error::Tag), } Ok(()) }
}
impl Wire for BinOp {
fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> { match self {
Self::InPlace(p0) => { w.push(0); p0.put(w)?; },
Self::Add => { w.push(1);  },
Self::Sub => { w.push(2);  },
Self::Mul => { w.push(3);  },
Self::MatMul => { w.push(4);  },
Self::TrueDiv => { w.push(5);  },
Self::FloorDiv => { w.push(6);  },
Self::Mod => { w.push(7);  },
Self::Pow => { w.push(8);  },
Self::BitOr => { w.push(9);  },
Self::BitAnd => { w.push(10);  },
Self::BitXor => { w.push(11);  },
Self::Shl => { w.push(12);  },
Self::Shr => { w.push(13);  },
} Ok(()) }
fn get(r: &mut Reader) -> Result<Self, Error> { Ok(match r.byte()? {
0 => Self::InPlace(<&'static str as Wire>::get(r)?),
1 => Self::Add,
2 => Self::Sub,
3 => Self::Mul,
4 => Self::MatMul,
5 => Self::TrueDiv,
6 => Self::FloorDiv,
7 => Self::Mod,
8 => Self::Pow,
9 => Self::BitOr,
10 => Self::BitAnd,
11 => Self::BitXor,
12 => Self::Shl,
13 => Self::Shr,
_ => return Err(Error::Tag), }) }
fn skip(r: &mut Reader) -> Result<(), Error> { match r.byte()? {
0 => { <&'static str as Wire>::skip(r)?; },
1 => {  },
2 => {  },
3 => {  },
4 => {  },
5 => {  },
6 => {  },
7 => {  },
8 => {  },
9 => {  },
10 => {  },
11 => {  },
12 => {  },
13 => {  },
_ => return Err(Error::Tag), } Ok(()) }
}
impl Wire for UnOp {
fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> { match self {
Self::Neg => { w.push(0);  },
Self::Not => { w.push(1);  },
Self::Invert => { w.push(2);  },
} Ok(()) }
fn get(r: &mut Reader) -> Result<Self, Error> { Ok(match r.byte()? {
0 => Self::Neg,
1 => Self::Not,
2 => Self::Invert,
_ => return Err(Error::Tag), }) }
fn skip(r: &mut Reader) -> Result<(), Error> { match r.byte()? {
0 => {  },
1 => {  },
2 => {  },
_ => return Err(Error::Tag), } Ok(()) }
}
impl Wire for CmpOp {
fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> { match self {
Self::Eq => { w.push(0);  },
Self::Ne => { w.push(1);  },
Self::Lt => { w.push(2);  },
Self::Le => { w.push(3);  },
Self::Gt => { w.push(4);  },
Self::Ge => { w.push(5);  },
Self::Is => { w.push(6);  },
Self::IsNot => { w.push(7);  },
Self::In => { w.push(8);  },
Self::NotIn => { w.push(9);  },
} Ok(()) }
fn get(r: &mut Reader) -> Result<Self, Error> { Ok(match r.byte()? {
0 => Self::Eq,
1 => Self::Ne,
2 => Self::Lt,
3 => Self::Le,
4 => Self::Gt,
5 => Self::Ge,
6 => Self::Is,
7 => Self::IsNot,
8 => Self::In,
9 => Self::NotIn,
_ => return Err(Error::Tag), }) }
fn skip(r: &mut Reader) -> Result<(), Error> { match r.byte()? {
0 => {  },
1 => {  },
2 => {  },
3 => {  },
4 => {  },
5 => {  },
6 => {  },
7 => {  },
8 => {  },
9 => {  },
_ => return Err(Error::Tag), } Ok(()) }
}
impl Wire for StarCallee {
fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> { match self {
Self::Stdlib(p0) => { w.push(0); p0.put(w)?; },
Self::Static(p0) => { w.push(1); p0.put(w)?; },
} Ok(()) }
fn get(r: &mut Reader) -> Result<Self, Error> { Ok(match r.byte()? {
0 => Self::Stdlib(<String as Wire>::get(r)?),
1 => Self::Static(<String as Wire>::get(r)?),
_ => return Err(Error::Tag), }) }
fn skip(r: &mut Reader) -> Result<(), Error> { match r.byte()? {
0 => { <String as Wire>::skip(r)?; },
1 => { <String as Wire>::skip(r)?; },
_ => return Err(Error::Tag), } Ok(()) }
}
impl Wire for Builtin {
fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> { match self {
Self::Print => { w.push(0);  },
Self::Len => { w.push(1);  },
Self::Str => { w.push(2);  },
Self::Int => { w.push(3);  },
Self::Float => { w.push(4);  },
Self::Abs => { w.push(5);  },
Self::Sum => { w.push(6);  },
Self::Min => { w.push(7);  },
Self::Max => { w.push(8);  },
Self::Bool => { w.push(9);  },
Self::List => { w.push(10);  },
Self::Tuple => { w.push(11);  },
Self::Reversed => { w.push(12);  },
Self::Exit => { w.push(13);  },
Self::Open => { w.push(14);  },
Self::Sorted => { w.push(15);  },
Self::Any => { w.push(16);  },
Self::All => { w.push(17);  },
Self::Round => { w.push(18);  },
Self::Pow => { w.push(19);  },
Self::DivMod => { w.push(20);  },
Self::Enumerate => { w.push(21);  },
Self::Zip => { w.push(22);  },
Self::Dict => { w.push(23);  },
Self::Set => { w.push(24);  },
Self::Frozenset => { w.push(25);  },
Self::Repr => { w.push(26);  },
Self::IsInstance => { w.push(27);  },
Self::Ord => { w.push(28);  },
Self::Chr => { w.push(29);  },
Self::Hex => { w.push(30);  },
Self::Complex => { w.push(31);  },
Self::Map => { w.push(32);  },
Self::Input => { w.push(33);  },
Self::Next => { w.push(34);  },
Self::Bytes => { w.push(35);  },
Self::Type => { w.push(36);  },
Self::GetAttr => { w.push(37);  },
Self::SetAttr => { w.push(38);  },
Self::HasAttr => { w.push(39);  },
Self::IsSubclass => { w.push(40);  },
Self::Iter => { w.push(41);  },
Self::Hash => { w.push(42);  },
Self::Slice => { w.push(43);  },
Self::Id => { w.push(44);  },
Self::Object => { w.push(45);  },
} Ok(()) }
fn get(r: &mut Reader) -> Result<Self, Error> { Ok(match r.byte()? {
0 => Self::Print,
1 => Self::Len,
2 => Self::Str,
3 => Self::Int,
4 => Self::Float,
5 => Self::Abs,
6 => Self::Sum,
7 => Self::Min,
8 => Self::Max,
9 => Self::Bool,
10 => Self::List,
11 => Self::Tuple,
12 => Self::Reversed,
13 => Self::Exit,
14 => Self::Open,
15 => Self::Sorted,
16 => Self::Any,
17 => Self::All,
18 => Self::Round,
19 => Self::Pow,
20 => Self::DivMod,
21 => Self::Enumerate,
22 => Self::Zip,
23 => Self::Dict,
24 => Self::Set,
25 => Self::Frozenset,
26 => Self::Repr,
27 => Self::IsInstance,
28 => Self::Ord,
29 => Self::Chr,
30 => Self::Hex,
31 => Self::Complex,
32 => Self::Map,
33 => Self::Input,
34 => Self::Next,
35 => Self::Bytes,
36 => Self::Type,
37 => Self::GetAttr,
38 => Self::SetAttr,
39 => Self::HasAttr,
40 => Self::IsSubclass,
41 => Self::Iter,
42 => Self::Hash,
43 => Self::Slice,
44 => Self::Id,
45 => Self::Object,
_ => return Err(Error::Tag), }) }
fn skip(r: &mut Reader) -> Result<(), Error> { match r.byte()? {
0 => {  },
1 => {  },
2 => {  },
3 => {  },
4 => {  },
5 => {  },
6 => {  },
7 => {  },
8 => {  },
9 => {  },
10 => {  },
11 => {  },
12 => {  },
13 => {  },
14 => {  },
15 => {  },
16 => {  },
17 => {  },
18 => {  },
19 => {  },
20 => {  },
21 => {  },
22 => {  },
23 => {  },
24 => {  },
25 => {  },
26 => {  },
27 => {  },
28 => {  },
29 => {  },
30 => {  },
31 => {  },
32 => {  },
33 => {  },
34 => {  },
35 => {  },
36 => {  },
37 => {  },
38 => {  },
39 => {  },
40 => {  },
41 => {  },
42 => {  },
43 => {  },
44 => {  },
45 => {  },
_ => return Err(Error::Tag), } Ok(()) }
}
impl Wire for Tag {
fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> { match self {
Self::Bottom => { w.push(0);  },
Self::Int => { w.push(1);  },
Self::BigInt => { w.push(2);  },
Self::Float => { w.push(3);  },
Self::Number => { w.push(4);  },
Self::Integer => { w.push(5);  },
Self::Bool => { w.push(6);  },
Self::Str => { w.push(7);  },
Self::Bytes => { w.push(8);  },
Self::List => { w.push(9);  },
Self::Tuple => { w.push(10);  },
Self::Dict => { w.push(11);  },
Self::Set => { w.push(12);  },
Self::Range => { w.push(13);  },
Self::Array => { w.push(14);  },
Self::NumpyDtype => { w.push(15);  },
Self::Complex => { w.push(16);  },
Self::None => { w.push(17);  },
Self::Object => { w.push(18);  },
Self::Exception => { w.push(19);  },
Self::Path => { w.push(20);  },
Self::File => { w.push(21);  },
Self::CsvWriter => { w.push(22);  },
Self::Pattern => { w.push(23);  },
Self::Match => { w.push(24);  },
Self::WFile => { w.push(25);  },
Self::Argparser => { w.push(26);  },
Self::Generator => { w.push(27);  },
Self::ExcClass => { w.push(28);  },
Self::Class => { w.push(29);  },
Self::BuiltinType => { w.push(30);  },
Self::Function => { w.push(31);  },
Self::Closure => { w.push(32);  },
Self::Widget => { w.push(33);  },
Self::Var => { w.push(34);  },
Self::Image => { w.push(35);  },
Self::Enum => { w.push(36);  },
Self::Top => { w.push(37);  },
} Ok(()) }
fn get(r: &mut Reader) -> Result<Self, Error> { Ok(match r.byte()? {
0 => Self::Bottom,
1 => Self::Int,
2 => Self::BigInt,
3 => Self::Float,
4 => Self::Number,
5 => Self::Integer,
6 => Self::Bool,
7 => Self::Str,
8 => Self::Bytes,
9 => Self::List,
10 => Self::Tuple,
11 => Self::Dict,
12 => Self::Set,
13 => Self::Range,
14 => Self::Array,
15 => Self::NumpyDtype,
16 => Self::Complex,
17 => Self::None,
18 => Self::Object,
19 => Self::Exception,
20 => Self::Path,
21 => Self::File,
22 => Self::CsvWriter,
23 => Self::Pattern,
24 => Self::Match,
25 => Self::WFile,
26 => Self::Argparser,
27 => Self::Generator,
28 => Self::ExcClass,
29 => Self::Class,
30 => Self::BuiltinType,
31 => Self::Function,
32 => Self::Closure,
33 => Self::Widget,
34 => Self::Var,
35 => Self::Image,
36 => Self::Enum,
37 => Self::Top,
_ => return Err(Error::Tag), }) }
fn skip(r: &mut Reader) -> Result<(), Error> { match r.byte()? {
0 => {  },
1 => {  },
2 => {  },
3 => {  },
4 => {  },
5 => {  },
6 => {  },
7 => {  },
8 => {  },
9 => {  },
10 => {  },
11 => {  },
12 => {  },
13 => {  },
14 => {  },
15 => {  },
16 => {  },
17 => {  },
18 => {  },
19 => {  },
20 => {  },
21 => {  },
22 => {  },
23 => {  },
24 => {  },
25 => {  },
26 => {  },
27 => {  },
28 => {  },
29 => {  },
30 => {  },
31 => {  },
32 => {  },
33 => {  },
34 => {  },
35 => {  },
36 => {  },
37 => {  },
_ => return Err(Error::Tag), } Ok(()) }
}
impl Wire for Inst {
fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> { match self {
Self::Const { dst,value } => { w.push(0); dst.put(w)?;value.put(w)?; },
Self::Bin { dst,op,lhs,rhs,offset } => { w.push(1); dst.put(w)?;op.put(w)?;lhs.put(w)?;rhs.put(w)?;offset.put(w)?; },
Self::Un { dst,op,val } => { w.push(2); dst.put(w)?;op.put(w)?;val.put(w)?; },
Self::Cmp { dst,op,lhs,rhs } => { w.push(3); dst.put(w)?;op.put(w)?;lhs.put(w)?;rhs.put(w)?; },
Self::LoadLocal { dst,local } => { w.push(4); dst.put(w)?;local.put(w)?; },
Self::StoreLocal { local,val } => { w.push(5); local.put(w)?;val.put(w)?; },
Self::LoadGlobal { dst,name } => { w.push(6); dst.put(w)?;name.put(w)?; },
Self::CheckBound { val,name } => { w.push(7); val.put(w)?;name.put(w)?; },
Self::StoreGlobal { name,val } => { w.push(8); name.put(w)?;val.put(w)?; },
Self::MakeFunction { dst,func,defaults,kwdefaults } => { w.push(9); dst.put(w)?;func.put(w)?;defaults.put(w)?;kwdefaults.put(w)?; },
Self::CallSuper { dst,obj,name,args,kwnames,class } => { w.push(10); dst.put(w)?;obj.put(w)?;name.put(w)?;args.put(w)?;kwnames.put(w)?;class.put(w)?; },
Self::MakeClosure { dst,func,cells } => { w.push(11); dst.put(w)?;func.put(w)?;cells.put(w)?; },
Self::BindClosure { dst } => { w.push(12); dst.put(w)?; },
Self::FunctionRef { dst,func } => { w.push(13); dst.put(w)?;func.put(w)?; },
Self::GetAttr { dst,obj,name } => { w.push(14); dst.put(w)?;obj.put(w)?;name.put(w)?; },
Self::SetAttr { obj,name,val } => { w.push(15); obj.put(w)?;name.put(w)?;val.put(w)?; },
Self::Construct { dst,class,args,kwnames } => { w.push(16); dst.put(w)?;class.put(w)?;args.put(w)?;kwnames.put(w)?; },
Self::ClassRef { dst,name } => { w.push(17); dst.put(w)?;name.put(w)?; },
Self::Subscript { dst,container,index } => { w.push(18); dst.put(w)?;container.put(w)?;index.put(w)?; },
Self::Slice { dst,container,start,end,step,start_none,end_none,step_none } => { w.push(19); dst.put(w)?;container.put(w)?;start.put(w)?;end.put(w)?;step.put(w)?;start_none.put(w)?;end_none.put(w)?;step_none.put(w)?; },
Self::IndexTuple { dst,container,items,slices } => { w.push(20); dst.put(w)?;container.put(w)?;items.put(w)?;slices.put(w)?; },
Self::SetSubscript { container,index,value } => { w.push(21); container.put(w)?;index.put(w)?;value.put(w)?; },
Self::SetSlice { container,start,end,value,start_none,end_none } => { w.push(22); container.put(w)?;start.put(w)?;end.put(w)?;value.put(w)?;start_none.put(w)?;end_none.put(w)?; },
Self::BuildSeq { dst,items,tuple } => { w.push(23); dst.put(w)?;items.put(w)?;tuple.put(w)?; },
Self::BuildConstKeyMap { dst,keys,values } => { w.push(24); dst.put(w)?;keys.put(w)?;values.put(w)?; },
Self::BuildMap { dst,pairs } => { w.push(25); dst.put(w)?;pairs.put(w)?; },
Self::BuildSet { dst,items } => { w.push(26); dst.put(w)?;items.put(w)?; },
Self::SetAdd { set,value } => { w.push(27); set.put(w)?;value.put(w)?; },
Self::SetUpdate { set,source } => { w.push(28); set.put(w)?;source.put(w)?; },
Self::ListExtend { list,source } => { w.push(29); list.put(w)?;source.put(w)?; },
Self::ListAppend { list,value } => { w.push(30); list.put(w)?;value.put(w)?; },
Self::MakeRange { dst,start,end,step } => { w.push(31); dst.put(w)?;start.put(w)?;end.put(w)?;step.put(w)?; },
Self::GetIter { dst,iterable } => { w.push(32); dst.put(w)?;iterable.put(w)?; },
Self::CallMethod { dst,obj,name,args,kwnames,generator } => { w.push(33); dst.put(w)?;obj.put(w)?;name.put(w)?;args.put(w)?;kwnames.put(w)?;generator.put(w)?; },
Self::CallStatic { dst,func,args,kwnames } => { w.push(34); dst.put(w)?;func.put(w)?;args.put(w)?;kwnames.put(w)?; },
Self::CallValue { dst,callee,args,kwnames } => { w.push(35); dst.put(w)?;callee.put(w)?;args.put(w)?;kwnames.put(w)?; },
Self::ContextExit { dst,manager } => { w.push(36); dst.put(w)?;manager.put(w)?; },
Self::CallStar { dst,callee,sequence } => { w.push(37); dst.put(w)?;callee.put(w)?;sequence.put(w)?; },
Self::MakeGenerator { dst,func,args,kwnames } => { w.push(38); dst.put(w)?;func.put(w)?;args.put(w)?;kwnames.put(w)?; },
Self::SetSent { val } => { w.push(39); val.put(w)?; },
Self::SentValue { dst } => { w.push(40); dst.put(w)?; },
Self::CallBuiltin { dst,builtin,args,key,reverse,sep,end } => { w.push(41); dst.put(w)?;builtin.put(w)?;args.put(w)?;key.put(w)?;reverse.put(w)?;sep.put(w)?;end.put(w)?; },
Self::FormatValue { dst,val,spec,conversion } => { w.push(42); dst.put(w)?;val.put(w)?;spec.put(w)?;conversion.put(w)?; },
Self::Import { dst,module,offset } => { w.push(43); dst.put(w)?;module.put(w)?;offset.put(w)?; },
Self::ModuleMember { dst,qualified,tag } => { w.push(44); dst.put(w)?;qualified.put(w)?;tag.put(w)?; },
Self::CallStdlib { dst,member,args,tag,kwnames } => { w.push(45); dst.put(w)?;member.put(w)?;args.put(w)?;tag.put(w)?;kwnames.put(w)?; },
Self::ImportFrom { dst,name,offset } => { w.push(46); dst.put(w)?;name.put(w)?;offset.put(w)?; },
Self::Catch { dst } => { w.push(47); dst.put(w)?; },
Self::ExcClass { dst,name } => { w.push(48); dst.put(w)?;name.put(w)?; },
Self::MakeExc { dst,cls,args } => { w.push(49); dst.put(w)?;cls.put(w)?;args.put(w)?; },
Self::SetCause { exc,cause } => { w.push(50); exc.put(w)?;cause.put(w)?; },
Self::Raise { exc } => { w.push(51); exc.put(w)?; },
Self::Reraise => { w.push(52);  },
Self::ExcPush { dst,exc } => { w.push(53); dst.put(w)?;exc.put(w)?; },
Self::ExcMatches { dst,exc,cls } => { w.push(54); dst.put(w)?;exc.put(w)?;cls.put(w)?; },
Self::ExcHandled { previous } => { w.push(55); previous.put(w)?; },
Self::BuildString { dst,parts } => { w.push(56); dst.put(w)?;parts.put(w)?; },
} Ok(()) }
fn get(r: &mut Reader) -> Result<Self, Error> { Ok(match r.byte()? {
0 => Self::Const { dst:<ValueId as Wire>::get(r)?,value:<Const as Wire>::get(r)? },
1 => Self::Bin { dst:<ValueId as Wire>::get(r)?,op:<BinOp as Wire>::get(r)?,lhs:<ValueId as Wire>::get(r)?,rhs:<ValueId as Wire>::get(r)?,offset:<usize as Wire>::get(r)? },
2 => Self::Un { dst:<ValueId as Wire>::get(r)?,op:<UnOp as Wire>::get(r)?,val:<ValueId as Wire>::get(r)? },
3 => Self::Cmp { dst:<ValueId as Wire>::get(r)?,op:<CmpOp as Wire>::get(r)?,lhs:<ValueId as Wire>::get(r)?,rhs:<ValueId as Wire>::get(r)? },
4 => Self::LoadLocal { dst:<ValueId as Wire>::get(r)?,local:<LocalId as Wire>::get(r)? },
5 => Self::StoreLocal { local:<LocalId as Wire>::get(r)?,val:<ValueId as Wire>::get(r)? },
6 => Self::LoadGlobal { dst:<ValueId as Wire>::get(r)?,name:<String as Wire>::get(r)? },
7 => Self::CheckBound { val:<ValueId as Wire>::get(r)?,name:<String as Wire>::get(r)? },
8 => Self::StoreGlobal { name:<String as Wire>::get(r)?,val:<ValueId as Wire>::get(r)? },
9 => Self::MakeFunction { dst:<ValueId as Wire>::get(r)?,func:<String as Wire>::get(r)?,defaults:<Option<ValueId> as Wire>::get(r)?,kwdefaults:<Option<ValueId> as Wire>::get(r)? },
10 => Self::CallSuper { dst:<ValueId as Wire>::get(r)?,obj:<ValueId as Wire>::get(r)?,name:<String as Wire>::get(r)?,args:<Vec<ValueId> as Wire>::get(r)?,kwnames:<Vec<String> as Wire>::get(r)?,class:<Option<String> as Wire>::get(r)? },
11 => Self::MakeClosure { dst:<ValueId as Wire>::get(r)?,func:<String as Wire>::get(r)?,cells:<ValueId as Wire>::get(r)? },
12 => Self::BindClosure { dst:<ValueId as Wire>::get(r)? },
13 => Self::FunctionRef { dst:<ValueId as Wire>::get(r)?,func:<String as Wire>::get(r)? },
14 => Self::GetAttr { dst:<ValueId as Wire>::get(r)?,obj:<ValueId as Wire>::get(r)?,name:<String as Wire>::get(r)? },
15 => Self::SetAttr { obj:<ValueId as Wire>::get(r)?,name:<String as Wire>::get(r)?,val:<ValueId as Wire>::get(r)? },
16 => Self::Construct { dst:<ValueId as Wire>::get(r)?,class:<String as Wire>::get(r)?,args:<Vec<ValueId> as Wire>::get(r)?,kwnames:<Vec<String> as Wire>::get(r)? },
17 => Self::ClassRef { dst:<ValueId as Wire>::get(r)?,name:<String as Wire>::get(r)? },
18 => Self::Subscript { dst:<ValueId as Wire>::get(r)?,container:<ValueId as Wire>::get(r)?,index:<ValueId as Wire>::get(r)? },
19 => Self::Slice { dst:<ValueId as Wire>::get(r)?,container:<ValueId as Wire>::get(r)?,start:<ValueId as Wire>::get(r)?,end:<ValueId as Wire>::get(r)?,step:<ValueId as Wire>::get(r)?,start_none:<bool as Wire>::get(r)?,end_none:<bool as Wire>::get(r)?,step_none:<bool as Wire>::get(r)? },
20 => Self::IndexTuple { dst:<ValueId as Wire>::get(r)?,container:<ValueId as Wire>::get(r)?,items:<Vec<ValueId> as Wire>::get(r)?,slices:<Vec<bool> as Wire>::get(r)? },
21 => Self::SetSubscript { container:<ValueId as Wire>::get(r)?,index:<ValueId as Wire>::get(r)?,value:<ValueId as Wire>::get(r)? },
22 => Self::SetSlice { container:<ValueId as Wire>::get(r)?,start:<ValueId as Wire>::get(r)?,end:<ValueId as Wire>::get(r)?,value:<ValueId as Wire>::get(r)?,start_none:<bool as Wire>::get(r)?,end_none:<bool as Wire>::get(r)? },
23 => Self::BuildSeq { dst:<ValueId as Wire>::get(r)?,items:<Vec<ValueId> as Wire>::get(r)?,tuple:<bool as Wire>::get(r)? },
24 => Self::BuildConstKeyMap { dst:<ValueId as Wire>::get(r)?,keys:<ValueId as Wire>::get(r)?,values:<Vec<ValueId> as Wire>::get(r)? },
25 => Self::BuildMap { dst:<ValueId as Wire>::get(r)?,pairs:<Vec<(ValueId, ValueId)> as Wire>::get(r)? },
26 => Self::BuildSet { dst:<ValueId as Wire>::get(r)?,items:<Vec<ValueId> as Wire>::get(r)? },
27 => Self::SetAdd { set:<ValueId as Wire>::get(r)?,value:<ValueId as Wire>::get(r)? },
28 => Self::SetUpdate { set:<ValueId as Wire>::get(r)?,source:<ValueId as Wire>::get(r)? },
29 => Self::ListExtend { list:<ValueId as Wire>::get(r)?,source:<ValueId as Wire>::get(r)? },
30 => Self::ListAppend { list:<ValueId as Wire>::get(r)?,value:<ValueId as Wire>::get(r)? },
31 => Self::MakeRange { dst:<ValueId as Wire>::get(r)?,start:<ValueId as Wire>::get(r)?,end:<ValueId as Wire>::get(r)?,step:<ValueId as Wire>::get(r)? },
32 => Self::GetIter { dst:<ValueId as Wire>::get(r)?,iterable:<ValueId as Wire>::get(r)? },
33 => Self::CallMethod { dst:<ValueId as Wire>::get(r)?,obj:<ValueId as Wire>::get(r)?,name:<String as Wire>::get(r)?,args:<Vec<ValueId> as Wire>::get(r)?,kwnames:<Vec<String> as Wire>::get(r)?,generator:<bool as Wire>::get(r)? },
34 => Self::CallStatic { dst:<ValueId as Wire>::get(r)?,func:<String as Wire>::get(r)?,args:<Vec<ValueId> as Wire>::get(r)?,kwnames:<Vec<String> as Wire>::get(r)? },
35 => Self::CallValue { dst:<ValueId as Wire>::get(r)?,callee:<ValueId as Wire>::get(r)?,args:<Vec<ValueId> as Wire>::get(r)?,kwnames:<Vec<String> as Wire>::get(r)? },
36 => Self::ContextExit { dst:<ValueId as Wire>::get(r)?,manager:<ValueId as Wire>::get(r)? },
37 => Self::CallStar { dst:<ValueId as Wire>::get(r)?,callee:<StarCallee as Wire>::get(r)?,sequence:<ValueId as Wire>::get(r)? },
38 => Self::MakeGenerator { dst:<ValueId as Wire>::get(r)?,func:<String as Wire>::get(r)?,args:<Vec<ValueId> as Wire>::get(r)?,kwnames:<Vec<String> as Wire>::get(r)? },
39 => Self::SetSent { val:<ValueId as Wire>::get(r)? },
40 => Self::SentValue { dst:<ValueId as Wire>::get(r)? },
41 => Self::CallBuiltin { dst:<ValueId as Wire>::get(r)?,builtin:<Builtin as Wire>::get(r)?,args:<Vec<ValueId> as Wire>::get(r)?,key:<Option<ValueId> as Wire>::get(r)?,reverse:<Option<ValueId> as Wire>::get(r)?,sep:<Option<ValueId> as Wire>::get(r)?,end:<Option<ValueId> as Wire>::get(r)? },
42 => Self::FormatValue { dst:<ValueId as Wire>::get(r)?,val:<ValueId as Wire>::get(r)?,spec:<Option<ValueId> as Wire>::get(r)?,conversion:<u8 as Wire>::get(r)? },
43 => Self::Import { dst:<ValueId as Wire>::get(r)?,module:<String as Wire>::get(r)?,offset:<usize as Wire>::get(r)? },
44 => Self::ModuleMember { dst:<ValueId as Wire>::get(r)?,qualified:<String as Wire>::get(r)?,tag:<Tag as Wire>::get(r)? },
45 => Self::CallStdlib { dst:<ValueId as Wire>::get(r)?,member:<String as Wire>::get(r)?,args:<Vec<ValueId> as Wire>::get(r)?,tag:<Tag as Wire>::get(r)?,kwnames:<Vec<String> as Wire>::get(r)? },
46 => Self::ImportFrom { dst:<ValueId as Wire>::get(r)?,name:<String as Wire>::get(r)?,offset:<usize as Wire>::get(r)? },
47 => Self::Catch { dst:<ValueId as Wire>::get(r)? },
48 => Self::ExcClass { dst:<ValueId as Wire>::get(r)?,name:<String as Wire>::get(r)? },
49 => Self::MakeExc { dst:<ValueId as Wire>::get(r)?,cls:<ValueId as Wire>::get(r)?,args:<Vec<ValueId> as Wire>::get(r)? },
50 => Self::SetCause { exc:<ValueId as Wire>::get(r)?,cause:<ValueId as Wire>::get(r)? },
51 => Self::Raise { exc:<ValueId as Wire>::get(r)? },
52 => Self::Reraise,
53 => Self::ExcPush { dst:<ValueId as Wire>::get(r)?,exc:<ValueId as Wire>::get(r)? },
54 => Self::ExcMatches { dst:<ValueId as Wire>::get(r)?,exc:<ValueId as Wire>::get(r)?,cls:<ValueId as Wire>::get(r)? },
55 => Self::ExcHandled { previous:<ValueId as Wire>::get(r)? },
56 => Self::BuildString { dst:<ValueId as Wire>::get(r)?,parts:<Vec<ValueId> as Wire>::get(r)? },
_ => return Err(Error::Tag), }) }
fn skip(r: &mut Reader) -> Result<(), Error> { match r.byte()? {
0 => { <ValueId as Wire>::skip(r)?;<Const as Wire>::skip(r)?; },
1 => { <ValueId as Wire>::skip(r)?;<BinOp as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<usize as Wire>::skip(r)?; },
2 => { <ValueId as Wire>::skip(r)?;<UnOp as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
3 => { <ValueId as Wire>::skip(r)?;<CmpOp as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
4 => { <ValueId as Wire>::skip(r)?;<LocalId as Wire>::skip(r)?; },
5 => { <LocalId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
6 => { <ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?; },
7 => { <ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?; },
8 => { <String as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
9 => { <ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?;<Option<ValueId> as Wire>::skip(r)?;<Option<ValueId> as Wire>::skip(r)?; },
10 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?;<Vec<String> as Wire>::skip(r)?;<Option<String> as Wire>::skip(r)?; },
11 => { <ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
12 => { <ValueId as Wire>::skip(r)?; },
13 => { <ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?; },
14 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?; },
15 => { <ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
16 => { <ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?;<Vec<String> as Wire>::skip(r)?; },
17 => { <ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?; },
18 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
19 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<bool as Wire>::skip(r)?;<bool as Wire>::skip(r)?;<bool as Wire>::skip(r)?; },
20 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?;<Vec<bool> as Wire>::skip(r)?; },
21 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
22 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<bool as Wire>::skip(r)?;<bool as Wire>::skip(r)?; },
23 => { <ValueId as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?;<bool as Wire>::skip(r)?; },
24 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?; },
25 => { <ValueId as Wire>::skip(r)?;<Vec<(ValueId, ValueId)> as Wire>::skip(r)?; },
26 => { <ValueId as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?; },
27 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
28 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
29 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
30 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
31 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
32 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
33 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?;<Vec<String> as Wire>::skip(r)?;<bool as Wire>::skip(r)?; },
34 => { <ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?;<Vec<String> as Wire>::skip(r)?; },
35 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?;<Vec<String> as Wire>::skip(r)?; },
36 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
37 => { <ValueId as Wire>::skip(r)?;<StarCallee as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
38 => { <ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?;<Vec<String> as Wire>::skip(r)?; },
39 => { <ValueId as Wire>::skip(r)?; },
40 => { <ValueId as Wire>::skip(r)?; },
41 => { <ValueId as Wire>::skip(r)?;<Builtin as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?;<Option<ValueId> as Wire>::skip(r)?;<Option<ValueId> as Wire>::skip(r)?;<Option<ValueId> as Wire>::skip(r)?;<Option<ValueId> as Wire>::skip(r)?; },
42 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<Option<ValueId> as Wire>::skip(r)?;<u8 as Wire>::skip(r)?; },
43 => { <ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?;<usize as Wire>::skip(r)?; },
44 => { <ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?;<Tag as Wire>::skip(r)?; },
45 => { <ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?;<Tag as Wire>::skip(r)?;<Vec<String> as Wire>::skip(r)?; },
46 => { <ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?;<usize as Wire>::skip(r)?; },
47 => { <ValueId as Wire>::skip(r)?; },
48 => { <ValueId as Wire>::skip(r)?;<String as Wire>::skip(r)?; },
49 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?; },
50 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
51 => { <ValueId as Wire>::skip(r)?; },
52 => {  },
53 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
54 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?; },
55 => { <ValueId as Wire>::skip(r)?; },
56 => { <ValueId as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?; },
_ => return Err(Error::Tag), } Ok(()) }
}
impl Wire for Terminator {
fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> { match self {
Self::Jump { target,args } => { w.push(0); target.put(w)?;args.put(w)?; },
Self::Branch { cond,then_block,then_args,else_block,else_args } => { w.push(1); cond.put(w)?;then_block.put(w)?;then_args.put(w)?;else_block.put(w)?;else_args.put(w)?; },
Self::ForIter { iter,element,body,body_args,exit,exit_args,exhausted } => { w.push(2); iter.put(w)?;element.put(w)?;body.put(w)?;body_args.put(w)?;exit.put(w)?;exit_args.put(w)?;exhausted.put(w)?; },
Self::StepGen { gen,item,body,body_args,exit,exit_args,exhausted } => { w.push(3); gen.put(w)?;item.put(w)?;body.put(w)?;body_args.put(w)?;exit.put(w)?;exit_args.put(w)?;exhausted.put(w)?; },
Self::Return(p0) => { w.push(4); p0.put(w)?; },
Self::Yield { value,resume,resume_args } => { w.push(5); value.put(w)?;resume.put(w)?;resume_args.put(w)?; },
Self::Suspend { value,resume } => { w.push(6); value.put(w)?;resume.put(w)?; },
Self::Trap(p0) => { w.push(7); p0.put(w)?; },
Self::Propagate => { w.push(8);  },
Self::Unset => { w.push(9);  },
} Ok(()) }
fn get(r: &mut Reader) -> Result<Self, Error> { Ok(match r.byte()? {
0 => Self::Jump { target:<BlockId as Wire>::get(r)?,args:<Vec<ValueId> as Wire>::get(r)? },
1 => Self::Branch { cond:<ValueId as Wire>::get(r)?,then_block:<BlockId as Wire>::get(r)?,then_args:<Vec<ValueId> as Wire>::get(r)?,else_block:<BlockId as Wire>::get(r)?,else_args:<Vec<ValueId> as Wire>::get(r)? },
2 => Self::ForIter { iter:<ValueId as Wire>::get(r)?,element:<ValueId as Wire>::get(r)?,body:<BlockId as Wire>::get(r)?,body_args:<Vec<ValueId> as Wire>::get(r)?,exit:<BlockId as Wire>::get(r)?,exit_args:<Vec<ValueId> as Wire>::get(r)?,exhausted:<Option<ValueId> as Wire>::get(r)? },
3 => Self::StepGen { gen:<ValueId as Wire>::get(r)?,item:<ValueId as Wire>::get(r)?,body:<BlockId as Wire>::get(r)?,body_args:<Vec<ValueId> as Wire>::get(r)?,exit:<BlockId as Wire>::get(r)?,exit_args:<Vec<ValueId> as Wire>::get(r)?,exhausted:<Option<ValueId> as Wire>::get(r)? },
4 => Self::Return(<ValueId as Wire>::get(r)?),
5 => Self::Yield { value:<ValueId as Wire>::get(r)?,resume:<BlockId as Wire>::get(r)?,resume_args:<Vec<ValueId> as Wire>::get(r)? },
6 => Self::Suspend { value:<ValueId as Wire>::get(r)?,resume:<BlockId as Wire>::get(r)? },
7 => Self::Trap(<String as Wire>::get(r)?),
8 => Self::Propagate,
9 => Self::Unset,
_ => return Err(Error::Tag), }) }
fn skip(r: &mut Reader) -> Result<(), Error> { match r.byte()? {
0 => { <BlockId as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?; },
1 => { <ValueId as Wire>::skip(r)?;<BlockId as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?;<BlockId as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?; },
2 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<BlockId as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?;<BlockId as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?;<Option<ValueId> as Wire>::skip(r)?; },
3 => { <ValueId as Wire>::skip(r)?;<ValueId as Wire>::skip(r)?;<BlockId as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?;<BlockId as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?;<Option<ValueId> as Wire>::skip(r)?; },
4 => { <ValueId as Wire>::skip(r)?; },
5 => { <ValueId as Wire>::skip(r)?;<BlockId as Wire>::skip(r)?;<Vec<ValueId> as Wire>::skip(r)?; },
6 => { <ValueId as Wire>::skip(r)?;<BlockId as Wire>::skip(r)?; },
7 => { <String as Wire>::skip(r)?; },
8 => {  },
9 => {  },
_ => return Err(Error::Tag), } Ok(()) }
}
impl Wire for Handler {
fn put(&self, w:&mut Vec<u8>)->Result<(),Error> {
self.block.put(w)?;
self.args.put(w)?;
Ok(()) }
fn get(r:&mut Reader)->Result<Self,Error> {
let block = <BlockId as Wire>::get(r)?;
let args = <Vec<ValueId> as Wire>::get(r)?;
Ok(Self { block,args }) }
fn skip(r:&mut Reader)->Result<(),Error> {
<BlockId as Wire>::skip(r)?;
<Vec<ValueId> as Wire>::skip(r)?;
Ok(()) }
}
impl Wire for Block {
fn put(&self, w:&mut Vec<u8>)->Result<(),Error> {
self.params.put(w)?;
self.insts.put(w)?;
self.term.put(w)?;
self.handler.put(w)?;
Ok(()) }
fn get(r:&mut Reader)->Result<Self,Error> {
let params = <Vec<ValueId> as Wire>::get(r)?;
let insts = <Vec<Inst> as Wire>::get(r)?;
let term = <Terminator as Wire>::get(r)?;
let handler = <Option<Handler> as Wire>::get(r)?;
Ok(Self { params,insts,term,handler }) }
fn skip(r:&mut Reader)->Result<(),Error> {
<Vec<ValueId> as Wire>::skip(r)?;
let n = r.count()?; for _ in 0..n { let offset = r.pos; let kind = *r.bytes.get(offset).ok_or(Error::Truncated)?; if r.track { r.index.push(offset as u32); if let Some(c) = r.hist.get_mut(kind as usize) { *c += 1; } else { return Err(Error::Tag); } } Inst::skip(r)?; }
<Terminator as Wire>::skip(r)?;
<Option<Handler> as Wire>::skip(r)?;
Ok(()) }
}
impl Wire for Func {
fn put(&self, w:&mut Vec<u8>)->Result<(),Error> {
self.name.put(w)?;
self.param_count.put(w)?;
self.locals.put(w)?;
self.blocks.put(w)?;
self.block_offsets.put(w)?;
self.vararg.put(w)?;
self.kwarg.put(w)?;
self.is_generator.put(w)?;
self.is_module_body.put(w)?;
self.value_count().put(w)?;
Ok(()) }
fn get(r:&mut Reader)->Result<Self,Error> {
let name = <String as Wire>::get(r)?;
let param_count = <usize as Wire>::get(r)?;
let locals = <Vec<String> as Wire>::get(r)?;
let blocks = <Vec<Block> as Wire>::get(r)?;
let block_offsets = <Vec<usize> as Wire>::get(r)?;
let vararg = <Option<LocalId> as Wire>::get(r)?;
let kwarg = <Option<LocalId> as Wire>::get(r)?;
let is_generator = <bool as Wire>::get(r)?;
let is_module_body = <bool as Wire>::get(r)?;
let next_value = <u32 as Wire>::get(r)?;
let mut out = Func::new(name);
out.param_count = param_count;
out.locals = locals;
out.blocks = blocks;
out.block_offsets = block_offsets;
out.vararg = vararg;
out.kwarg = kwarg;
out.is_generator = is_generator;
out.is_module_body = is_module_body;
out.restore_snapshot_value_count(next_value);
Ok(out) }
fn skip(r:&mut Reader)->Result<(),Error> {
<String as Wire>::skip(r)?;
<usize as Wire>::skip(r)?;
<Vec<String> as Wire>::skip(r)?;
<Vec<Block> as Wire>::skip(r)?;
<Vec<usize> as Wire>::skip(r)?;
<Option<LocalId> as Wire>::skip(r)?;
<Option<LocalId> as Wire>::skip(r)?;
<bool as Wire>::skip(r)?;
<bool as Wire>::skip(r)?;
<u32 as Wire>::skip(r)?;
Ok(()) }
}
#[cfg(test)]
pub fn samples_flatconst()->Vec<FlatConst> { vec![
FlatConst::None,
FlatConst::Bool(true),
FlatConst::Int(7),
FlatConst::BigInt("snapshot 台北".into()),
FlatConst::Float(1.25),
FlatConst::Str("snapshot 台北".into()),
FlatConst::Tuple(vec![7]),
FlatConst::CodeObject("snapshot 台北".into()),
FlatConst::Complex(1.25,1.25),
] }
#[cfg(test)]
pub fn samples_binop()->Vec<BinOp> { vec![
BinOp::InPlace("+="),
BinOp::Add,
BinOp::Sub,
BinOp::Mul,
BinOp::MatMul,
BinOp::TrueDiv,
BinOp::FloorDiv,
BinOp::Mod,
BinOp::Pow,
BinOp::BitOr,
BinOp::BitAnd,
BinOp::BitXor,
BinOp::Shl,
BinOp::Shr,
] }
#[cfg(test)]
pub fn samples_unop()->Vec<UnOp> { vec![
UnOp::Neg,
UnOp::Not,
UnOp::Invert,
] }
#[cfg(test)]
pub fn samples_cmpop()->Vec<CmpOp> { vec![
CmpOp::Eq,
CmpOp::Ne,
CmpOp::Lt,
CmpOp::Le,
CmpOp::Gt,
CmpOp::Ge,
CmpOp::Is,
CmpOp::IsNot,
CmpOp::In,
CmpOp::NotIn,
] }
#[cfg(test)]
pub fn samples_starcallee()->Vec<StarCallee> { vec![
StarCallee::Stdlib("snapshot 台北".into()),
StarCallee::Static("snapshot 台北".into()),
] }
#[cfg(test)]
pub fn samples_builtin()->Vec<Builtin> { vec![
Builtin::Print,
Builtin::Len,
Builtin::Str,
Builtin::Int,
Builtin::Float,
Builtin::Abs,
Builtin::Sum,
Builtin::Min,
Builtin::Max,
Builtin::Bool,
Builtin::List,
Builtin::Tuple,
Builtin::Reversed,
Builtin::Exit,
Builtin::Open,
Builtin::Sorted,
Builtin::Any,
Builtin::All,
Builtin::Round,
Builtin::Pow,
Builtin::DivMod,
Builtin::Enumerate,
Builtin::Zip,
Builtin::Dict,
Builtin::Set,
Builtin::Frozenset,
Builtin::Repr,
Builtin::IsInstance,
Builtin::Ord,
Builtin::Chr,
Builtin::Hex,
Builtin::Complex,
Builtin::Map,
Builtin::Input,
Builtin::Next,
Builtin::Bytes,
Builtin::Type,
Builtin::GetAttr,
Builtin::SetAttr,
Builtin::HasAttr,
Builtin::IsSubclass,
Builtin::Iter,
Builtin::Hash,
Builtin::Slice,
Builtin::Id,
Builtin::Object,
] }
#[cfg(test)]
pub fn samples_tag()->Vec<Tag> { vec![
Tag::Bottom,
Tag::Int,
Tag::BigInt,
Tag::Float,
Tag::Number,
Tag::Integer,
Tag::Bool,
Tag::Str,
Tag::Bytes,
Tag::List,
Tag::Tuple,
Tag::Dict,
Tag::Set,
Tag::Range,
Tag::Array,
Tag::NumpyDtype,
Tag::Complex,
Tag::None,
Tag::Object,
Tag::Exception,
Tag::Path,
Tag::File,
Tag::CsvWriter,
Tag::Pattern,
Tag::Match,
Tag::WFile,
Tag::Argparser,
Tag::Generator,
Tag::ExcClass,
Tag::Class,
Tag::BuiltinType,
Tag::Function,
Tag::Closure,
Tag::Widget,
Tag::Var,
Tag::Image,
Tag::Enum,
Tag::Top,
] }
#[cfg(test)]
pub fn samples_inst()->Vec<Inst> { vec![
Inst::Const { dst:ValueId(0),value:Const::Tuple(vec![Const::None,Const::Bool(true),Const::Int(-7),Const::Float(-0.0),Const::Str("hello".into()),Const::CodeObject("f".into()),Const::Complex(1.0,2.0),Const::Tuple(vec![])]) },
Inst::Bin { dst:ValueId(0),op:BinOp::InPlace("+="),lhs:ValueId(0),rhs:ValueId(0),offset:7 },
Inst::Un { dst:ValueId(0),op:UnOp::Neg,val:ValueId(0) },
Inst::Cmp { dst:ValueId(0),op:CmpOp::Eq,lhs:ValueId(0),rhs:ValueId(0) },
Inst::LoadLocal { dst:ValueId(0),local:LocalId(0) },
Inst::StoreLocal { local:LocalId(0),val:ValueId(0) },
Inst::LoadGlobal { dst:ValueId(0),name:"snapshot 台北".into() },
Inst::CheckBound { val:ValueId(0),name:"snapshot 台北".into() },
Inst::StoreGlobal { name:"snapshot 台北".into(),val:ValueId(0) },
Inst::MakeFunction { dst:ValueId(0),func:"snapshot 台北".into(),defaults:Some(ValueId(0)),kwdefaults:Some(ValueId(0)) },
Inst::CallSuper { dst:ValueId(0),obj:ValueId(0),name:"snapshot 台北".into(),args:vec![ValueId(0)],kwnames:vec!["snapshot 台北".into()],class:Some("snapshot 台北".into()) },
Inst::MakeClosure { dst:ValueId(0),func:"snapshot 台北".into(),cells:ValueId(0) },
Inst::BindClosure { dst:ValueId(0) },
Inst::FunctionRef { dst:ValueId(0),func:"snapshot 台北".into() },
Inst::GetAttr { dst:ValueId(0),obj:ValueId(0),name:"snapshot 台北".into() },
Inst::SetAttr { obj:ValueId(0),name:"snapshot 台北".into(),val:ValueId(0) },
Inst::Construct { dst:ValueId(0),class:"snapshot 台北".into(),args:vec![ValueId(0)],kwnames:vec!["snapshot 台北".into()] },
Inst::ClassRef { dst:ValueId(0),name:"snapshot 台北".into() },
Inst::Subscript { dst:ValueId(0),container:ValueId(0),index:ValueId(0) },
Inst::Slice { dst:ValueId(0),container:ValueId(0),start:ValueId(0),end:ValueId(0),step:ValueId(0),start_none:true,end_none:true,step_none:true },
Inst::IndexTuple { dst:ValueId(0),container:ValueId(0),items:vec![ValueId(0)],slices:vec![true] },
Inst::SetSubscript { container:ValueId(0),index:ValueId(0),value:ValueId(0) },
Inst::SetSlice { container:ValueId(0),start:ValueId(0),end:ValueId(0),value:ValueId(0),start_none:true,end_none:true },
Inst::BuildSeq { dst:ValueId(0),items:vec![ValueId(0)],tuple:true },
Inst::BuildConstKeyMap { dst:ValueId(0),keys:ValueId(0),values:vec![ValueId(0)] },
Inst::BuildMap { dst:ValueId(0),pairs:vec![(ValueId(0),ValueId(0))] },
Inst::BuildSet { dst:ValueId(0),items:vec![ValueId(0)] },
Inst::SetAdd { set:ValueId(0),value:ValueId(0) },
Inst::SetUpdate { set:ValueId(0),source:ValueId(0) },
Inst::ListExtend { list:ValueId(0),source:ValueId(0) },
Inst::ListAppend { list:ValueId(0),value:ValueId(0) },
Inst::MakeRange { dst:ValueId(0),start:ValueId(0),end:ValueId(0),step:ValueId(0) },
Inst::GetIter { dst:ValueId(0),iterable:ValueId(0) },
Inst::CallMethod { dst:ValueId(0),obj:ValueId(0),name:"snapshot 台北".into(),args:vec![ValueId(0)],kwnames:vec!["snapshot 台北".into()],generator:true },
Inst::CallStatic { dst:ValueId(0),func:"snapshot 台北".into(),args:vec![ValueId(0)],kwnames:vec!["snapshot 台北".into()] },
Inst::CallValue { dst:ValueId(0),callee:ValueId(0),args:vec![ValueId(0)],kwnames:vec!["snapshot 台北".into()] },
Inst::ContextExit { dst:ValueId(0),manager:ValueId(0) },
Inst::CallStar { dst:ValueId(0),callee:StarCallee::Stdlib("snapshot 台北".into()),sequence:ValueId(0) },
Inst::MakeGenerator { dst:ValueId(0),func:"snapshot 台北".into(),args:vec![ValueId(0)],kwnames:vec!["snapshot 台北".into()] },
Inst::SetSent { val:ValueId(0) },
Inst::SentValue { dst:ValueId(0) },
Inst::CallBuiltin { dst:ValueId(0),builtin:Builtin::Print,args:vec![ValueId(0)],key:Some(ValueId(0)),reverse:Some(ValueId(0)),sep:Some(ValueId(0)),end:Some(ValueId(0)) },
Inst::FormatValue { dst:ValueId(0),val:ValueId(0),spec:Some(ValueId(0)),conversion:7 },
Inst::Import { dst:ValueId(0),module:"snapshot 台北".into(),offset:7 },
Inst::ModuleMember { dst:ValueId(0),qualified:"snapshot 台北".into(),tag:Tag::Bottom },
Inst::CallStdlib { dst:ValueId(0),member:"snapshot 台北".into(),args:vec![ValueId(0)],tag:Tag::Bottom,kwnames:vec!["snapshot 台北".into()] },
Inst::ImportFrom { dst:ValueId(0),name:"snapshot 台北".into(),offset:7 },
Inst::Catch { dst:ValueId(0) },
Inst::ExcClass { dst:ValueId(0),name:"snapshot 台北".into() },
Inst::MakeExc { dst:ValueId(0),cls:ValueId(0),args:vec![ValueId(0)] },
Inst::SetCause { exc:ValueId(0),cause:ValueId(0) },
Inst::Raise { exc:ValueId(0) },
Inst::Reraise,
Inst::ExcPush { dst:ValueId(0),exc:ValueId(0) },
Inst::ExcMatches { dst:ValueId(0),exc:ValueId(0),cls:ValueId(0) },
Inst::ExcHandled { previous:ValueId(0) },
Inst::BuildString { dst:ValueId(0),parts:vec![ValueId(0)] },
] }
#[cfg(test)]
pub fn samples_terminator()->Vec<Terminator> { vec![
Terminator::Jump { target:BlockId(0),args:vec![ValueId(0)] },
Terminator::Branch { cond:ValueId(0),then_block:BlockId(0),then_args:vec![ValueId(0)],else_block:BlockId(0),else_args:vec![ValueId(0)] },
Terminator::ForIter { iter:ValueId(0),element:ValueId(0),body:BlockId(0),body_args:vec![ValueId(0)],exit:BlockId(0),exit_args:vec![ValueId(0)],exhausted:Some(ValueId(0)) },
Terminator::StepGen { gen:ValueId(0),item:ValueId(0),body:BlockId(0),body_args:vec![ValueId(0)],exit:BlockId(0),exit_args:vec![ValueId(0)],exhausted:Some(ValueId(0)) },
Terminator::Return(ValueId(0)),
Terminator::Yield { value:ValueId(0),resume:BlockId(0),resume_args:vec![ValueId(0)] },
Terminator::Suspend { value:ValueId(0),resume:BlockId(0) },
Terminator::Trap("snapshot 台北".into()),
Terminator::Propagate,
Terminator::Unset,
] }
