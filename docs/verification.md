# Verification Harness

`harness/` is a zero-dependency Rust crate that qualifies the repository in
five independent ways, one `#[test]` per arm. Optional arms skip (rather than
fail) when their external program is absent, so the suite is green on a bare
toolchain and complete in CI.

Run locally:

```sh
cargo test --manifest-path harness/Cargo.toml
```

CI runs the same suite through `.github/workflows/verification-harness.yml`,
which additionally pins the Java guest backend.

## Arms

1. **Manifest** (`manifest.rs`) — parses `.atto.pkg.toml` with a hand-rolled
   TOML mini-parser and checks `schema_version = "1"`, the `project.name`
   allowlist, a `project.version`, `source.roots` (must include `tests`, the
   root that exists on disk here), and `build.library_profile`; then asserts
   every referenced path exists.

2. **Node models** (`models.rs`) — runs each pinned `.test.mjs` file under
   `tests/` with `node` and asserts exit 0. Three pre-existing tests
   (`oresllm-backend-binding`, `oresllm-native-aot-script`,
   `source-free-ci-provenance`) are excluded: they fail on this branch for
   environment/branch-drift reasons unrelated to the harness, and the
   additive-only rule keeps the harness from editing existing code. The 16
   pinned files are listed in `MODELS`.

3. **z3 proofs** (`proofs.rs`) — atto-ci ships no `.smt2` files, so the arm
   pins an empty proof and reports a skip. The shape matches the
   full-featured repositories so adding a proof later is a constants-only
   change.

4. **Pinned Java guest** (`guest.rs`) — gated on `ATTO_COMPILER_CLASSES` and
   `ATTO_CLASSPATH_FILE` (and optionally `ATTO_JAVA`). It mirrors the
   repository's `atto-ci.yml` qualification pattern: `OresMain --check` on the
   repository, `OresMain` on the manifest entry point
   (`tests/scenarios/hello.atto`, expected stdout `PASS ci-fixture`), and
   `OresMain` on the scenario file under `tests/scenarios/`. The backend
   commit is pinned by `PINNED_COMPILER_SHA`.

5. **Parser self-tests** (`tests/verification.rs`) — exercises the TOML
   mini-parser directly.

## Layout

```
harness/
  Cargo.toml
  src/
    lib.rs
    support.rs       # run/which helpers, RunOutput
    manifest.rs      # arm 1
    models.rs        # arm 2
    proofs.rs        # arm 3
    guest.rs         # arm 4
  tests/
    verification.rs  # arm wiring + parser self-tests (arm 5)
```