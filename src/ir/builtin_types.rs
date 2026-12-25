//! Native built-in class identities. These share TAG_CLASS with user classes,
//! but occupy a reserved range, outside the dense user-class tables.
//!
//! The first five are the classes pyib can also construct through a class
//! value and subclass (`ALL`). The rest are identities only: what `type(v)`
//! answers for a list, a dict, `None` and so on, comparable with `is` and
//! named by `__name__`, but not callable through a value.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum BuiltinType {
    Str,
    Int,
    Float,
    Bool,
    Tuple,
    List,
    Dict,
    Set,
    Frozenset,
    Bytes,
    Bytearray,
    Memoryview,
    Range,
    Complex,
    NoneType,
    NdArray,
    Function,
    DefaultDict,
    Counter,
    OrderedDict,
    Slice,
    Object,
}

impl BuiltinType {
    /// Constructible and subclassable through a class value.
    pub const ALL: [Self; 5] = [Self::Str, Self::Int, Self::Float, Self::Bool, Self::Tuple];
    /// Callable through a class value (`t = list; t(xs)`, `type(x)()`): the
    /// five above, the containers, the `collections` kinds, and `object`.
    pub const CALLABLE: [Self; 14] = [
        Self::Str, Self::Int, Self::Float, Self::Bool, Self::Tuple, Self::List, Self::Dict,
        Self::Set, Self::Bytearray, Self::Memoryview, Self::DefaultDict, Self::Counter,
        Self::OrderedDict, Self::Object,
    ];
    /// Every identity, the five above first.
    pub const IDENTITIES: [Self; 22] = [
        Self::Str, Self::Int, Self::Float, Self::Bool, Self::Tuple, Self::List, Self::Dict,
        Self::Set, Self::Frozenset, Self::Bytes, Self::Bytearray, Self::Memoryview, Self::Range,
        Self::Complex, Self::NoneType, Self::NdArray, Self::Function, Self::DefaultDict,
        Self::Counter, Self::OrderedDict, Self::Slice, Self::Object,
    ];
    pub const BASE: u64 = 1 << 30;

    /// One of the constructible five, by builtin name.
    pub fn from_name(name: &str) -> Option<Self> {
        Self::ALL.into_iter().find(|ty| ty.name() == name)
    }

    /// Any identity a builtin name spells (`list`, `dict`, ...), for a name
    /// loaded as a value.
    pub fn identity_from_name(name: &str) -> Option<Self> {
        Self::IDENTITIES
            .into_iter()
            .filter(|ty| ty.is_builtin_name())
            .find(|ty| ty.name() == name)
    }

    pub fn from_ref(name: &str) -> Option<Self> {
        let name = name.strip_prefix("$builtins:")?;
        Self::IDENTITIES.into_iter().find(|ty| ty.name() == name)
    }

    pub fn name(self) -> &'static str {
        match self {
            Self::Str => "str",
            Self::Int => "int",
            Self::Float => "float",
            Self::Bool => "bool",
            Self::Tuple => "tuple",
            Self::List => "list",
            Self::Dict => "dict",
            Self::Set => "set",
            Self::Frozenset => "frozenset",
            Self::Bytes => "bytes",
            Self::Bytearray => "bytearray",
            Self::Memoryview => "memoryview",
            Self::Range => "range",
            Self::Complex => "complex",
            Self::NoneType => "NoneType",
            Self::NdArray => "ndarray",
            Self::Function => "function",
            Self::DefaultDict => "defaultdict",
            Self::Counter => "Counter",
            Self::OrderedDict => "OrderedDict",
            Self::Slice => "slice",
            Self::Object => "object",
        }
    }

    /// Whether the name is bound in `builtins` (`NoneType` and friends are not).
    fn is_builtin_name(self) -> bool {
        !matches!(
            self,
            Self::NoneType | Self::NdArray | Self::Function | Self::DefaultDict | Self::Counter
                | Self::OrderedDict
        )
    }

    pub fn reference(self) -> String {
        format!("$builtins:{}", self.name())
    }

    pub fn index(self) -> u64 {
        // Explicit offsets matching PYIB_TYPE_* in runtime/core/pyib_rt.h
        // (slot 20 is PYIB_TYPE_NOTIMPLEMENTED).
        let offset = match self {
            Self::Str => 0,
            Self::Int => 1,
            Self::Float => 2,
            Self::Bool => 3,
            Self::Tuple => 4,
            Self::List => 5,
            Self::Dict => 6,
            Self::Set => 7,
            Self::Frozenset => 8,
            Self::Bytes => 9,
            Self::Range => 10,
            Self::Complex => 11,
            Self::NoneType => 12,
            Self::NdArray => 13,
            Self::Function => 14,
            Self::DefaultDict => 15,
            Self::Counter => 16,
            Self::OrderedDict => 17,
            Self::Slice => 18,
            Self::Object => 19,
            Self::Bytearray => 21,
            Self::Memoryview => 22,
        };
        Self::BASE + offset
    }
}
