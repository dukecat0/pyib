//! Native built-in class identities. These share TAG_CLASS with user classes,
//! but occupy a reserved range, outside the dense user-class tables.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum BuiltinType {
    Str,
    Int,
    Float,
    Bool,
    Tuple,
}

impl BuiltinType {
    pub const ALL: [Self; 5] = [Self::Str, Self::Int, Self::Float, Self::Bool, Self::Tuple];
    pub const BASE: u64 = 1 << 30;

    pub fn from_name(name: &str) -> Option<Self> {
        Self::ALL.into_iter().find(|ty| ty.name() == name)
    }

    pub fn from_ref(name: &str) -> Option<Self> {
        Self::from_name(name.strip_prefix("$builtins:")?)
    }

    pub fn name(self) -> &'static str {
        match self {
            Self::Str => "str",
            Self::Int => "int",
            Self::Float => "float",
            Self::Bool => "bool",
            Self::Tuple => "tuple",
        }
    }

    pub fn reference(self) -> String {
        format!("$builtins:{}", self.name())
    }

    pub fn index(self) -> u64 {
        Self::BASE + self as u64
    }
}
