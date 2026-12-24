//! Arm 2 — node test scripts.
//!
//! Executes the bounded node test scripts under `tests/`, asserting each
//! exits 0. Three scripts fail on the default branch for pre-existing
//! reasons and are deliberately excluded (the additive-only rule forbids
//! fixing existing files here):
//!
//! * `tests/oresllm-backend-binding.test.mjs` — regex drift against the
//!   current C# source (`/OresllmScalarIntersectionCases\(\);/`).
//! * `tests/oresllm-native-aot-script.test.mjs` — same class of drift.
//! * `tests/source-free-ci-provenance.test.mjs` — expects
//!   `.github/workflows/source-free-ci-provenance.yml`, which no longer
//!   exists on this branch.

use crate::support::{repo_root, run, which};

/// Every node test script pinned by this arm, in alphabetical order.
pub const MODELS: &[&str] = &[
    "tests/actor-counter-parity.test.mjs",
    "tests/borrow-mir-v1-contract.test.mjs",
    "tests/declarative-export-native.test.mjs",
    "tests/declarative-export-trailing-boundary.test.mjs",
    "tests/ecosystem-member-identity-gate-20261105.test.mjs",
    "tests/merge_readiness_dual_reviewer_mutations_20261107.test.mjs",
    "tests/merge_readiness_job_name_collision_20261107.test.mjs",
    "tests/merge_readiness_postflight_readback_20261107.test.mjs",
    "tests/merge_readiness_probe_20261106.test.mjs",
    "tests/merge_readiness_readback_setup_only_20261107.test.mjs",
    "tests/merge_readiness_review_chronology_base_sha_20261107.test.mjs",
    "tests/oresllm-budget-extension.test.mjs",
    "tests/oresllm-evidence-admission.test.mjs",
    "tests/oresllm-scalar-contract.test.mjs",
    "tests/strict_github_evidence_20261106.test.mjs",
    "tests/value-block-range-v0-harness.test.mjs",
];

pub enum NodeArm {
    Ran(Vec<(String, crate::support::RunOutput)>),
    Skipped(String),
}

/// Run every test script with `node`. Skips when node is not on PATH.
pub fn run_models() -> NodeArm {
    let node = match which("node") {
        Some(node) => node,
        None => return NodeArm::Skipped("node not found on PATH".into()),
    };
    let root = repo_root();
    let mut results = Vec::new();
    for model in MODELS {
        assert!(
            root.join(model).is_file(),
            "model {model} is missing from the repository"
        );
        let out = run(
            node.to_str().expect("node path is utf-8"),
            &[model],
            &root,
        );
        assert!(
            out.ok(),
            "node {model} exited with {:?}\n--- stdout ---\n{}\n--- stderr ---\n{}",
            out.status,
            out.stdout,
            out.stderr,
        );
        results.push(((*model).to_string(), out));
    }
    NodeArm::Ran(results)
}