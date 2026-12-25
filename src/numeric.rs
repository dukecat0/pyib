//! Integer transport never rounds. Preserve legacy exact-i64/f64 inline values;
//! all other integers travel as canonical decimal strings backed by BigInts.
pub(crate) const INTEGER_LIMIT: f64 = 9007199254740992.0;
pub(crate) const SMALL_INTEGER_MAX: i64 = 9007199254740991;
pub(crate) const INEXACT_INTEGER: &str = "integer constant requires a bigint payload";
const INVALID_MARKER: &str = "invalid pyib numeric constant marker";

pub(crate) fn integer_payload(value: i64) -> Result<f64, &'static str> {
    let payload = value as f64;
    if payload as i128 == value as i128 {
        Ok(payload)
    } else {
        Err(INEXACT_INTEGER)
    }
}

pub(crate) fn json_integer_payload(number: &serde_json::Number) -> Result<f64, &'static str> {
    integer_payload(number.as_i64().ok_or(INEXACT_INTEGER)?)
}

fn canonical_decimal(decimal: &str) -> bool {
    let digits = decimal.strip_prefix('-').unwrap_or(decimal);
    !digits.is_empty()
        && digits.bytes().all(|byte| byte.is_ascii_digit())
        && (digits == "0" || !digits.starts_with('0'))
        && decimal != "-0"
}

/// Inline only after proving the original i64 survives f64 conversion exactly.
pub(crate) fn small_integer(decimal: &str) -> Option<i64> {
    if !canonical_decimal(decimal) {
        return None;
    }
    let value = decimal.parse::<i64>().ok()?;
    integer_payload(value).ok().map(|_| value)
}

/// A validated, unambiguous marker, never a string or a coerced JSON number.
pub(crate) fn bigint_decimal(value: &serde_json::Value) -> Option<&str> {
    let map = value.as_object()?;
    if map.len() != 1 {
        return None;
    }
    let decimal = map.get("__pyib_bigint__")?.as_str()?;
    let digits = decimal.strip_prefix('-').unwrap_or(decimal);
    let outside_contiguous = digits.len() > 16 || (digits.len() == 16 && digits > "9007199254740991");
    (canonical_decimal(decimal) && outside_contiguous).then_some(decimal)
}

/// Ruff keeps large literals as their original token (including radix and
/// underscores), not as an i64. Convert that token using integer digits only.
pub(crate) fn source_integer_decimal(token: &str) -> String {
    let token = token.replace('_', "");
    let (radix, digits) = match token.get(..2) {
        Some("0x" | "0X") => (16, &token[2..]),
        Some("0o" | "0O") => (8, &token[2..]),
        Some("0b" | "0B") => (2, &token[2..]),
        _ => {
            let digits = token.trim_start_matches('0');
            return if digits.is_empty() { "0".to_owned() } else { digits.to_owned() };
        }
    };
    // Little-endian base-10 digits. Each step fits in u16 even for base 16.
    let mut decimal = vec![0u8];
    for digit in digits.chars() {
        let mut carry = digit.to_digit(radix).expect("parser-validated integer digit") as u16;
        for value in &mut decimal {
            let next = u16::from(*value) * radix as u16 + carry;
            *value = (next % 10) as u8;
            carry = next / 10;
        }
        while carry != 0 {
            decimal.push((carry % 10) as u8);
            carry /= 10;
        }
    }
    decimal.into_iter().rev().map(|digit| char::from(b'0' + digit)).collect()
}

/// Encode an already canonical integer without giving JSON a chance to round it.
pub(crate) fn integer_json(decimal: &str) -> serde_json::Value {
    if let Some(value) = small_integer(decimal) {
        serde_json::json!(value)
    } else {
        assert!(canonical_decimal(decimal), "integer transport requires canonical decimal");
        serde_json::json!({"__pyib_bigint__": decimal})
    }
}

pub(crate) fn validate_json_constants(value: &serde_json::Value) -> Result<(), &'static str> {
    match value {
        serde_json::Value::Array(items) => {
            for item in items {
                validate_json_constants(item)?;
            }
        }
        serde_json::Value::Object(map) => {
            if bigint_decimal(value).is_some() {
                return Ok(());
            }
            // `...`, which `lower_const` loads (see `normalize` in the bridge).
            if map.len() == 1 && map.get("__pyib_ellipsis__") == Some(&serde_json::Value::Bool(true)) {
                return Ok(());
            }
            // `b"..."`, including inside tuple constants such as default tuples.
            if map.len() == 1
                && map
                    .get("__pyib_bytes__")
                    .and_then(|bytes| bytes.as_array())
                    .is_some_and(|bytes| bytes.iter().all(|b| b.as_u64().is_some_and(|n| n <= 255)))
            {
                return Ok(());
            }
            // Keep complex constants distinct too, and reject objects that mix
            // marker kinds or hide extra fields beside a valid-looking marker.
            let complex = map.get("__pyib_complex__").and_then(|parts| parts.as_array());
            if map.len() != 1 || !complex.is_some_and(|parts| {
                parts.len() == 2 && parts.iter().all(|part| part.as_f64().is_some())
            }) {
                return Err(INVALID_MARKER);
            }
        }
        _ => {}
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn exact_legacy_inline_integers_are_preserved() {
        for value in [9007199254740992, -9007199254740992, 1 << 60, i64::MIN] {
            assert!(integer_payload(value).is_ok(), "{value} is exact");
        }
    }

    #[test]
    fn bigint_markers_require_one_canonical_decimal_string() {
        use serde_json::json;
        for value in [
            json!({"__pyib_bigint__": "9007199254740992"}),
            json!({"__pyib_bigint__": "-1234567890123456789012345678901234567890"}),
        ] {
            assert!(validate_json_constants(&value).is_ok(), "{value}");
        }
        for decimal in ["", " 9007199254740992", "9007199254740992 ", "+9007199254740992",
            "09007199254740992", "-09007199254740992", "-0", "0", "1", "-1",
            "9.007199254740992e15", "9007199254740992.0", "９００７１９９２５４７４０９９２", "--9007199254740992"] {
            let value = json!({"__pyib_bigint__": decimal});
            assert!(validate_json_constants(&value).is_err(), "accepted {value}");
        }
        for value in [json!({"__pyib_bigint__": 9007199254740992u64}),
            json!({"__pyib_bigint__": true}), json!({"__pyib_bigint__": null}),
            json!({"__pyib_bigint__": "9007199254740992", "extra": 1}),
            json!({"__pyib_bigint__": "9007199254740992", "__pyib_complex__": [0, 0]}),
            json!({}), json!({"unknown": "9007199254740992"}),
            json!([0, [{"__pyib_bigint__": "9007199254740992 "}]])] {
            assert!(validate_json_constants(&value).is_err(), "accepted {value}");
        }
    }

    #[test]
    fn validates_original_integer_before_rounding() {
        for value in [
            0,
            1,
            -1,
            9007199254740991,
            -9007199254740991,
        ] {
            assert!(integer_payload(value).is_ok(), "{value}");
        }
        for value in [9007199254740993, -9007199254740993, i64::MAX] {
            assert!(integer_payload(value).is_err(), "{value}");
        }
        for text in [
            "9007199254740993",
            "9223372036854775807",
            "18446744073709551615",
        ] {
            let nested = serde_json::from_str(&format!("[0, [{text}]]")).unwrap();
            assert!(validate_json_constants(&nested).is_ok());
        }
        let floats = serde_json::from_str("[9007199254740993.0, 1e300]").unwrap();
        assert!(validate_json_constants(&floats).is_ok());
    }
}
