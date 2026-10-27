// Pinned Goose a108677: GCC -fsanitize=undefined reports a misaligned f64 store.
// This file deliberately preserves the failing direct-literal-push expression.
import os;
enum Item { Number {value:f64}, Empty }
var output:Item..[>..] = [];
fn main() {
    for i in 3 { output.push(Item.Number {value:i + 0.25}); }
    for item in output { match item { Number n => { print(n.value); }, Empty => {} } }
}
