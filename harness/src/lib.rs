//! Zero-dependency verification harness for `atto-ci`.
//!
//! Four independent arms, each runnable via `cargo test`:
//!
//! 1. [`manifest`] — validates `.atto.pkg.toml` with a hand-rolled TOML
//!    mini-parser (no external crate, so the harness stays hermetic).
//! 2. [`models`] — executes the node test scripts under `tests/`
//!    and asserts each exits 0.
//! 3. [`proofs`] — runs the z3 SMT2 proof when one is pinned; this
//!    repository ships no `.smt2` files, so the arm reports a skip.
//! 4. [`guest`] — drives the real Atto guest through the pinned Java backend
//!    (`dev.oreslang.launcher.OresMain`), gated on `ATTO_COMPILER_CLASSES` and
//!    `ATTO_CLASSPATH_FILE`; skipped when those are unset.
//!
//! See `docs/verification.md` for the operator-facing description.

pub mod guest;
pub mod manifest;
pub mod models;
pub mod proofs;
pub mod support;