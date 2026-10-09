//! Exactness contract for integer constants in the current f64 payload ABI.
//! Arithmetic conservatively requires |result| < 2^53; constants may include
//! larger integers when the original i64 survives conversion exactly.
pub(crate) const INTEGER_LIMIT: f64 = 9007199254740992.0;
pub(crate) const INEXACT_INTEGER: &str =
    "integer constant cannot be represented exactly by pyib's f64 payload";

pub(crate) fn integer_payload(value: i64) -> Result<f64, &'static str> {
    let payload = value as f64;
    // i128 avoids the saturating f64 -> i64 cast accepting i64::MAX: it rounds
    // to 2^63, then saturates back to i64::MAX despite losing precision.
    if payload as i128 == value as i128 {
        Ok(payload)
    } else {
        Err(INEXACT_INTEGER)
    }
}

pub(crate) fn json_integer_payload(number: &serde_json::Number) -> Result<f64, &'static str> {
    integer_payload(number.as_i64().ok_or(INEXACT_INTEGER)?)
}

pub(crate) fn validate_json_constants(value: &serde_json::Value) -> Result<(), &'static str> {
    match value {
        serde_json::Value::Number(number) if !number.is_f64() => {
            json_integer_payload(number)?;
        }
        serde_json::Value::Array(items) => {
            for item in items {
                validate_json_constants(item)?;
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
    fn validates_original_integer_before_rounding() {
        for value in [
            0,
            1,
            -1,
            9007199254740991,
            9007199254740992,
            -9007199254740992,
            1 << 60,
            i64::MIN,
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
            assert!(validate_json_constants(&nested).is_err());
        }
        let floats = serde_json::from_str("[9007199254740993.0, 1e300]").unwrap();
        assert!(validate_json_constants(&floats).is_ok());
    }
}
