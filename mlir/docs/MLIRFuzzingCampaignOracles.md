# MLIR fuzzing campaign oracles

This page collects MLIR's subproject oracles. Each oracle below contains its own
**criteria** (what to file and what not to file) and **clustering rules**.
Filing rates follow the MLIR-wide rate conventions stated once below.
**Findings not covered by these oracles are handled directly according to the
project-wide [Fuzzing campaigns
guide](../../llvm/docs/FuzzingCampaigns.md#uncovered-oracle-rules)** (its
uncovered-items rules and its rules on sign-off stalls and oracle promotion);
this page does not define separate rules for uncovered items.

**Priority**: within MLIR, the input categories covered by the criteria of the
oracles below take priority over the project-level default criteria; input
categories they do not cover fall back to the project-level default criteria.
This document is reviewed and revised by MLIR maintainers within MLIR's own
documentation directory and does not require project-wide LLVM approval.

## MLIR-wide filing rate conventions (shared across all oracles on this page)

These rate conventions govern **only the filing pace of findings already allowed
to be filed** (by one of the oracles below, or by sign-off under the project
guide), and apply uniformly to all oracles on this page:

- Follow the default filing rate (1-3 issues per batch, with at least 1-2 days
  between batches), unless a maintainer asks for a slower pace, in which case
  follow the slower pace. If a sign-off post agrees on a specific rate for a
  category, follow the rate agreed in that post.
  <!-- Pending decision A: confirm the default rate numbers (currently 1-3 per batch, 1-2 days apart). -->

---

## 1. MLIR text and bytecode parser oracle (parser / bytecode oracle)

Scope: the MLIR text parser and bytecode reader (corresponding to in-tree
targets such as `mlir-text-parser-fuzzer` and `mlir-bytecode-parser-fuzzer`).

### Criteria for what to file and what not to file

**What to file (criteria covered by this oracle; must satisfy the first two items and at least one point under the second):**

- **Input is within the parser contract**: any text byte stream (not starting
  with the bytecode magic number) or any byte stream starting with the MLIR
  bytecode magic (`ML\xefR`), including syntactically broken, truncated, or
  malformed-field inputs. The parser's contract for any input is to emit a
  diagnostic and return cleanly; it does not require the input to be valid.
- **It exhibits a clear robustness or memory-safety error**:
  - Segmentation fault, assertion failure, heap-use-after-free, out-of-bounds
    read/write, or undefined behavior (UB);
  - Unprotected infinite recursion or stack overflow (as opposed to emitting a
    diagnostic under a documented nesting-depth limit);
  - An infinite loop or memory growth far beyond normal linear expectations for
    the input size, with no reasonable complexity explanation (include the
    input size and timing/memory measurements).

**What not to file (explicitly excluded by this oracle, even if produced by a parser fuzzer):**

- **Rejected with a normal diagnostic**: malformed input is cleanly rejected by
  the parser with an error diagnostic and a failure exit code, with no crash and
  no assertion. This is correct behavior.
- **Diagnostics for unregistered dialects**: the parser is allowed to run in an
  environment with `allowUnregisteredDialects()` enabled. Normal diagnostics
  caused by an op/dialect not being registered are **not bugs**.
- **Issues only triggered by a downstream verifier or pass**: crashes or
  miscompilations that only appear when running the verifier or a pass *after*
  the text has been successfully parsed **do not belong to this parser oracle's
  criteria** (if the input is valid IR that passes the verifier, check it under
  the Pass pipeline oracle below; if the input itself is invalid and not a
  verifier gap, it is an uncovered or excluded case).

### Clustering rules

- **Search for duplicates first**: search existing open and closed issues, and
  search for the same assertion message or crash stack-top function.
- **Group by crash location and parser root cause**: use **crash stack-top
  location / assertion location + triggering parser function and root cause**
  as the unit of clustering. Multiple malformed inputs with the same root cause
  in the same parser function or triggering the same assertion are **merged
  into one issue** (give one minimal primary reproducer in the body and list
  other representative variants after it); do not file separate issues for
  every permutation of malformed bytes. File separate issues only when the root
  causes differ (a logic bug in a different parser function, a different source
  of out-of-bounds access).
- **Self-containment**: each issue includes a minimal reproducer (the original
  text snippet or hex bytes), the exact command to reproduce (including
  `mlir-opt` or parser tool flags), the commit/version, and the ASan or
  assertion output. A meta-issue may group links to parser findings from the
  same batch, but each individual issue must be reproducible without relying on
  the meta-issue.

## 2. MLIR pass and dialect pipeline oracle (pass / dialect pipeline oracle)

Scope: correctness issues in transformation and compilation pipelines such as
optimization passes, canonicalization, dialect conversion/lowering, and
bufferization.

### Criteria for what to file and what not to file

**MLIR definition of "valid IR"**: IR that passes the `mlir-opt` verifier and
where every operation satisfies its ODS-declared constraints (types,
attributes, operand/result constraints, and traits) as well as its documented
semantics (not merely IR that is syntactically parseable).

**What to file (covered by this oracle, including two special inclusions over the project default criteria):**

- **Included by default**: findings on valid IR where behavior violates a clear
  contract (crash, assertion failure, miscompilation, producing invalid IR that
  violates invariants) and the expected behavior is unambiguous.
- **Special inclusion 1: cross-dialect combinations produced by real toolchains**:
  combinations of dialects not designed to be mixed directly are normally
  excluded by default (see below), **but if the triggering combination is
  actually produced by a real toolchain** (such as `iree-compile`, the MLIR
  paths of torch-mlir / Flang, or official `mlir-opt` standard pipelines), it is
  included in this oracle.
- **Special inclusion 2: verifier gaps themselves**: IR violates an invariant
  explicitly written in documentation/ODS, but the MLIR verifier fails to reject
  it. **The verifier gap itself** is a bug covered by this oracle (this **takes
  priority over** the project default criteria's general exclusion of "invalid
  inputs"; downstream failures are clustered according to the "Clustering
  rules" below).

**What not to file (explicitly excluded by this oracle):**

- **Combinations of dialects not designed to be mixed**: for example, mixing
  `func` with `transform`, or `llvm` with `tensor`, directly without their
  corresponding standard conversions, where you cannot demonstrate that a real
  toolchain produces the combination.
- **Internal conventions of test-only components**: internal testing conventions
  or artificial assertion conditions of the `test` dialect or test-only
  passes / test interfaces.
- **Contrived pass orders detached from realistic pipelines**: failures that can
  only be triggered by obscure, non-standard, or manually stitched pass orders
  and for which no real use case or producer justification can be given (this
  does not exclude general pipelines such as standard canonicalization,
  standard dialect conversion/lowering, LICM, or bufferization).
- **Differences allowed by floating-point and approximation semantics**:
  numerical differences under flags allowing fast-math / reassociation /
  approximate expansion, reasonable precision error from approximate math
  implementations, and `-0.0` sign differences when strict floating-point
  semantics are not required. Conversely, changing result types/shapes, folding
  dimensions incorrectly, or computing clearly wrong values without fast-math
  flags are clear errors (not excluded).
- **Purely experimental configurations with no users**: failures triggered only
  under experimental passes/flags disabled by default and with no known real
  project usage (unless allowed through the project-level [uncovered-items
  rules](../../llvm/docs/FuzzingCampaigns.md#uncovered-oracle-rules)).
- **Pure optimization quality**: missed optimizations that do not produce wrong
  results, or generated code not being compact enough (following the default
  exclusion; if MLIR later decides to allow a specific category, add its
  criteria directly in this section and add the corresponding rate convention
  at the top).
  <!-- Optional confirmation: keep this default exclusion of pure optimization quality, or allow specific categories in MLIR? -->

**Outside scope and held back (an uncovered category, not directly allowed to be filed):**

- **Medium-priority errors with no real producer**: the IR passes the verifier
  and clearly computes wrong results, but can only be triggered by manually
  constructed IR (no frontend or upstream pass can be found that produces it).
  These belong to categories **not directly covered** by this oracle. Whether
  and how they may be filed is handled directly under the project-wide
  [rules for handling findings not covered by an
  oracle](../../llvm/docs/FuzzingCampaigns.md#uncovered-oracle-rules); this
  oracle does not grant permission to file them on its own.

### Clustering rules

- **Search for duplicates first**: search existing issues (same pass / pattern
  name plus key op combinations). If a similar report already exists, add the
  reproducer there instead of opening a new issue.
- **Group by transformation logic root cause**: when the same canonicalization
  pattern, the same fold, or the same lowering logic bug is triggered by
  different ops, different element types, or different shape combinations,
  **merge them into one issue** (one minimal primary reproducer in the body,
  with other representative trigger variations listed after it). Do not open
  separate issues per op kind; file separately only when the root cause lies in
  a different pattern/lowering implementation.
- **Verifier gaps do not implicate unrelated downstream failures (with an independent root cause exception)**:
  - Multiple downstream pass crashes/assertions caused by the **same confirmed
    verifier gap** are grouped under that verifier gap's issue (as supplementary
    reproducers or child issue links); **do not open a separate issue for every
    downstream pass**.
  - If you can demonstrate that a downstream failure has an **independent root
    cause that does not depend on that invalid property** (the problem still
    reproduces on valid IR after removing the non-essential operation/attribute
    that triggered the verifier gap), it may be filed as a separate issue with
    its own root cause, explaining its relationship to the verifier gap issue
    in the description.
- **Topic meta-issues and self-containment**: group filed issues from this
  campaign by topic (for example, conversions, vector/scalable-vector,
  linalg/tensor folds, etc.) in a GitHub meta-issue and link it in the *Related
  issues / fuzzing campaign* field. Each individual issue's body must contain
  the complete minimal `.mlir` file and the full `mlir-opt` command line.

