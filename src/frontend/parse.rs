//! Parsing, and the one thing the bytecode frontend cannot do: point at source.
//!
//! `dis` over a subprocess hands back offsets into a code object, so a
//! diagnostic can say "offset 46" and nothing more. Here a refusal carries a
//! byte range into a file that is still on disk, which is what turns
//! "unsupported construct" into `script.py:12:5: 'with' is not supported`.

use std::fmt;
use std::fs;
use std::path::{Path, PathBuf};

use super::hir::Span;

/// A source file, kept alongside its line starts so a span can be reported.
pub struct Source {
    pub path: PathBuf,
    pub text: String,
    /// Byte offset of the first character of each line, ascending.
    line_starts: Vec<usize>,
}

impl Source {
    pub fn read(path: &Path) -> Result<Self, std::io::Error> {
        let text = fs::read_to_string(path)?;
        Ok(Self::new(path.to_path_buf(), text))
    }

    pub fn new(path: PathBuf, text: String) -> Self {
        let mut line_starts = vec![0];
        line_starts.extend(
            text.bytes()
                .enumerate()
                .filter(|(_, byte)| *byte == b'\n')
                .map(|(index, _)| index + 1),
        );
        Self {
            path,
            text,
            line_starts,
        }
    }

    /// One-based line and column for a byte offset. The column counts
    /// characters rather than bytes, so a line with an em dash in it still
    /// points where a reader's cursor would be.
    pub fn line_col(&self, offset: usize) -> (usize, usize) {
        let line = match self.line_starts.binary_search(&offset) {
            Ok(index) => index,
            Err(index) => index - 1,
        };
        let start = self.line_starts[line];
        let column = self.text[start..offset.min(self.text.len())].chars().count();
        (line + 1, column + 1)
    }
}

/// Something the source frontend will not compile: a syntax error, or a
/// construct outside the subset. Both are the same kind of answer -- a place
/// and a sentence -- so both are this type.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Diagnostic {
    pub path: PathBuf,
    pub line: usize,
    pub column: usize,
    pub message: String,
}

impl fmt::Display for Diagnostic {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(
            f,
            "{}:{}:{}: {}",
            self.path.display(),
            self.line,
            self.column,
            self.message
        )
    }
}

impl std::error::Error for Diagnostic {}

impl Source {
    /// Turn a span and a sentence into a reportable diagnostic.
    pub fn diagnose(&self, span: Span, message: impl Into<String>) -> Diagnostic {
        let (line, column) = self.line_col(span.start);
        Diagnostic {
            path: self.path.clone(),
            line,
            column,
            message: message.into(),
        }
    }
}

/// Parse a file into ruff's AST.
///
/// The parser accepts the whole language, which is deliberate: rejecting is
/// `resolve`'s job and it rejects *by name*. A parser that only knew the subset
/// would report "unexpected token" where the useful answer is "`with` is not
/// supported".
pub fn parse(source: &Source) -> Result<ruff_python_ast::ModModule, Diagnostic> {
    match ruff_python_parser::parse_module(&source.text) {
        Ok(parsed) => Ok(parsed.into_syntax()),
        Err(error) => {
            let range = error.location;
            let span = Span::new(range.start().to_usize(), range.end().to_usize());
            Err(source.diagnose(span, error.error.to_string()))
        }
    }
}
