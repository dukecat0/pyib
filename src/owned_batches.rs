//! Opt-in, source-only specialization of locally consumed string batches.
pub(crate) fn backend() -> Result<Option<i64>, String> {
    match std::env::var("PYIB_OWNED_BATCHES").as_deref() {
        Err(std::env::VarError::NotPresent) | Ok("") | Ok("off") => Ok(None),
        Ok("c") => Ok(Some(0)),
        Ok("goose") => Ok(Some(1)),
        _ => Err("PYIB_OWNED_BATCHES must be off, c, or goose".into()),
    }
}

pub(crate) fn intrinsic(name: &str) -> Option<(&'static str, usize)> {
    match name {
        "$pyib.owned_enable" => Some(("pyib_owned_batch_enable", 2)),
        "$pyib.owned_append" => Some(("pyib_owned_batch_append", 2)),
        "$pyib.owned_join" => Some(("pyib_owned_batch_join", 2)),
        _ => None,
    }
}
