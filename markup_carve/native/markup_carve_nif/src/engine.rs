//! Running carve-rs off the BEAM scheduler stack, and mapping its errors.

use std::any::Any;
use std::thread;

/// Virtual stack reservation for the engine thread; pages commit lazily.
const STACK: usize = 64 * 1024 * 1024;

/// Error category, encoded as an atom (`:profile_violation`, `:invalid_ast`, ...).
#[derive(NifUnitEnum, Clone, Copy, Debug)]
pub enum ErrorKind {
    ProfileViolation,
    InvalidAst,
    Render,
    InvalidOption,
    Panic,
}

/// Encodes as `{:error, {kind, message}}` when returned in a `Result`.
pub type NifError = (ErrorKind, String);

pub fn error(kind: ErrorKind, e: impl std::fmt::Display) -> NifError {
    (kind, e.to_string())
}

/// Maps a carve-rs error to its category.
pub fn engine(e: carve::api::Error) -> NifError {
    use carve::api::Error as E;
    let kind = match &e {
        E::Input { .. } => ErrorKind::ProfileViolation,
        E::Tree(_) | E::Layout { .. } | E::Patch { .. } => ErrorKind::InvalidAst,
        E::Option { .. } | E::Unsupported { .. } => ErrorKind::InvalidOption,
        _ => ErrorKind::Render,
    };
    error(kind, e)
}

pub fn invalid_option(message: impl Into<String>) -> NifError {
    (ErrorKind::InvalidOption, message.into())
}

/// Runs carve-rs on a scoped thread with a large stack (BEAM dirty schedulers
/// have ~320 KB stacks; the engine recurses to its 200-container cap) and turns
/// a panic into `{:panic, message}` instead of unwinding into the VM.
pub fn isolated<T: Send>(f: impl FnOnce() -> Result<T, NifError> + Send) -> Result<T, NifError> {
    thread::scope(|scope| {
        let handle = thread::Builder::new()
            .name("markup-carve-engine".into())
            .stack_size(STACK)
            .spawn_scoped(scope, f)
            .map_err(|e| error(ErrorKind::Panic, e))?;
        handle
            .join()
            .unwrap_or_else(|payload| Err((ErrorKind::Panic, panic_message(payload))))
    })
}

fn panic_message(payload: Box<dyn Any + Send>) -> String {
    match payload.downcast::<String>() {
        Ok(s) => *s,
        Err(payload) => match payload.downcast::<&str>() {
            Ok(s) => (*s).to_string(),
            Err(_) => "carve engine panicked".to_string(),
        },
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn panic_kind_and_message(result: Result<(), NifError>) -> String {
        match result {
            Err((ErrorKind::Panic, message)) => message,
            other => panic!("expected a panic error, got {other:?}"),
        }
    }

    #[test]
    fn isolated_returns_the_closure_result() {
        assert!(matches!(isolated(|| Ok(7)), Ok(7)));
        assert!(matches!(
            isolated::<()>(|| Err(invalid_option("bad"))),
            Err((ErrorKind::InvalidOption, m)) if m == "bad"
        ));
    }

    #[test]
    fn isolated_turns_panics_into_errors() {
        let n = 3;
        assert_eq!(
            panic_kind_and_message(isolated(|| panic!("formatted {n}"))),
            "formatted 3"
        );
        assert_eq!(
            panic_kind_and_message(isolated(|| panic!("literal"))),
            "literal"
        );
        assert_eq!(
            panic_kind_and_message(isolated(|| std::panic::panic_any(1))),
            "carve engine panicked"
        );
    }
}
