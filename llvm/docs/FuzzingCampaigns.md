# Fuzzing campaigns

## Introduction

Fuzzing and other automated testing can find bugs faster than developers can
triage them. This document defines the workflow for reporting batch fuzzing
findings: the criteria, clustering rules, and filing rates used to file issues,
and how findings not covered by an oracle can obtain sign-off to be filed.

If you are filing a single bug, follow
[How to submit an LLVM bug report](HowToSubmitABug.md); a campaign thread is not
needed. This document mainly defines **general process conventions**: when a
subproject has its own oracle, that oracle takes priority over the default
fallback oracle given in this document; if something is still not covered by
this document, refer to the [rules for uncovered
oracles](#uncovered-oracle-rules), unless the subproject has its own rules for
such cases, in which case the subproject's rules apply. See the
[subprojects that currently have a custom oracle](#custom-oracle-subprojects).
Every issue filed on GitHub must be self-contained and follow the
[AI policy](AIToolPolicy.md).

<a id="custom-oracle-subprojects"></a>

## Subprojects with a custom oracle

| Subproject | Custom oracle document |
| --- | --- |
| MLIR | [MLIRFuzzingCampaignOracles.md](../../mlir/docs/MLIRFuzzingCampaignOracles.md) |

To become a subproject with a custom oracle, a subproject creates an oracle
document in its own documentation directory (stating its criteria, clustering
rules, and applicable filing rate rules), lands it through that subproject's own
documentation review, and adds a link to it in the table above. Subprojects not
listed in the table above use the general default oracle below directly.

<a id="default-oracle"></a>

## General default oracle

This general oracle primarily serves as the oracle fallback for projects that
are not yet listed among the [subprojects with a custom
oracle](#custom-oracle-subprojects), giving them reasonably clear issue filing
criteria, clustering criteria, and filing rate standards. These three standards
are specified in the three subsections below.

### 1. Issue filing criteria

**What to file (must satisfy all of the following):**

- **Clear incorrect behavior**: a compiler or tool crash, assertion failure,
  undefined behavior or memory safety error, a demonstrable miscompilation, or
  output/IR that violates documented invariants.
- **Within the component's input contract**:
  - **Parsers, deserializers, and file-format readers** (such as assembly,
    bitcode, object-file, or DWARF readers, and MLIR text or bytecode parsers):
    their contract is to emit a diagnostic and exit cleanly on **any input**
    without crashing. Crashes triggered by malformed or corrupted inputs are
    therefore **within contract**.
  - **Optimization, transformation, and code generation components**: the
    contract only covers **valid inputs that satisfy documented
    preconditions** (source programs without UB; IR that passes the verifier
    and satisfies the preconditions documented for that pass). Failures
    triggered by invalid inputs that violate these preconditions are outside
    the contract (unless explicitly included by a subproject oracle or a
    sign-off decision).
- **Reachable from real producers (for optimizations and backends)**: the
  triggering input can be produced by real tool paths, such as language
  frontends, existing upstream passes (e.g., the vectorizer), official
  conversion/import tools, or common compiler flag combinations.
- **Unambiguous expected behavior**: documentation or the language/interface
  specification gives a clear answer for the expected behavior, rather than
  leaving the point to implementation freedom allowed by the specification.

**What not to file (excluded by default):**

- **Pure optimization quality findings**: missed optimizations, generated code
  with a suboptimal instruction count, or non-contractual performance
  fluctuations (unless a subproject oracle explicitly includes them, or they
  violate a written performance contract).
- **Invalid inputs violating preconditions**: the input itself violates the
  component's documented preconditions, and the component does not promise to
  handle such inputs.
- **Unspecified behavior differences permitted by the specification**:
  including differences caused by UB in the source program itself, unspecified
  evaluation order, or precision tolerances allowed by the specification.
- **Unconfirmed or known duplicates**: candidates that cannot be reliably
  reproduced locally, and findings confirmed to duplicate existing issues
  (unconfirmed items are kept in a pending-review list or not filed; confirmed
  duplicates are not filed again).

### 2. Clustering criteria

- **Search for duplicates before filing**: search both open and closed issues
  before filing. Do not open a new issue for an already-reported root cause; if
  you have a new valid triggering case, add it as supplementary information on
  the existing issue.
- **Merge the same root cause into one issue**: when multiple test cases point
  to the same root cause (the same faulty check or the same faulty
  transformation logic), report them in one issue (give one minimal primary
  reproducer in the body and list the other triggering cases after it). **Only
  file separate issues when the root causes differ.**
- **Meta-issues only group by topic; they do not replace self-containment**:
  multiple issues under the same campaign or component topic may be linked from
  a meta-issue, but **each individual issue must be self-contained** (minimal
  reproducer, exact command, commit, and expected/actual behavior). A triager
  must not have to leave GitHub or open an external list to handle it.

### 3. Filing rate criteria

- **Default rate**: for the same campaign filing against the same component,
  the default is **1-3 issues per batch, with at least 1-2 days between
  batches**.
  <!-- Pending decision A: confirm the default rate numbers (currently 1-3 issues per batch, at least 1-2 days between batches). -->
- **Rate governs pacing, not permission to file**: rate rules only constrain
  **how fast findings already allowed under the whitelist are filed**;
  exceeding the rate violates these rules. A filing rate is never itself a
  basis for filing (whether a finding may be filed is decided by the tiered
  matching and whitelist rules below).
- **Slower requests take precedence**: when the relevant maintainer explicitly
  asks in a discussion or in a sign-off post for a slower pace, holding a
  category, or pausing, follow that slower arrangement. If a sign-off post sets
  a specific filing rate for a category, follow the rate agreed in that post
  (otherwise follow the default rate above).
- **Subproject rate conventions**: if a subproject needs different batch sizes
  or intervals for its own oracle, it may state them uniformly in its subproject
  oracle document; they apply to findings covered by that subproject's oracle.

<a id="tiered-matching"></a>

## Tiered matching rules

Before filing, check which rules apply in the following order:

1. **Check the subproject oracle first**: if the subproject has its own oracle
   (see [Subprojects with a custom
   oracle](#custom-oracle-subprojects)), judge the finding by that subproject
   oracle first. If the subproject has separate rules for cases outside its
   scope, follow the subproject's rules.
2. **Then check the general default oracle**: if there is no subproject oracle,
   or the finding is not covered by existing rules and falls back to the
   default, use the [general default oracle](#default-oracle).
3. **If still uncovered, request sign-off**: if the general default oracle also
   does not cover it, request sign-off as described in [Handling findings not
   covered by an oracle](#uncovered-oracle-rules).

Together, these tiers form a **whitelist policy: a `fuzzing-found` type issue
may only be filed in the following three cases**:

1. **It matches a subproject oracle** (and follows the applicable clustering
   and filing rate conventions).
2. **It matches the general default oracle** (and follows the clustering and
   filing rate criteria).
3. **A sign-off request was posted on Discourse and it was explicitly agreed
   that the issue may be filed** (within the scope explicitly agreed in that
   post; see [Handling findings not covered by an
   oracle](#uncovered-oracle-rules)).

**Outside these three cases, filing `fuzzing-found` type issues is not allowed.**
Nobody replying in the thread, nobody objecting, or nobody responding for a long
time does not count as case 3 and must not be treated as permission to file. For
how to handle such situations, see [Handling stalled sign-off in a
thread](#thread-review-stall).

<a id="filing-rules"></a>

## Issue filing rules

When filing an issue using the [fuzzing-found
template](../../.github/ISSUE_TEMPLATE/fuzzer-bug.md), the `Related issues /
fuzzing campaign` field in the template (referred to below as the **oracle /
campaign field**) is **required** and must contain **either** `oracle` **or**
`campaign` (exactly one of the two):

- **Filling in `oracle`**: you must state the **specific oracle rule** this
  issue matches, down to a concrete, checkable provision (for example, naming
  which filing criterion or special inclusion rule under which subproject
  oracle or under the general default oracle applies). **It is not allowed to
  give only a link to an oracle document**, nor a vague statement such as
  "matches the fuzzing oracle".
- **Filling in `campaign`**: you must give a link to **the specific Discourse
  post that explicitly agreed to allow findings like this one to be filed** (a
  permalink to a single post, such as
  `https://discourse.llvm.org/t/<topic>/<id>/<post-number>`), and the category,
  scope, and conditions agreed in that post must cover this issue. **It is not
  allowed to give only a thread link (link to the top of the thread).**
- **Hard admission condition**: an issue of the `fuzzing-found` type (an issue
  filed with the fuzzing-found template) may be submitted only if it satisfies
  this either-or requirement. **If neither option is satisfied, or only a
  document link or only a thread link is given, this type of issue must not be
  filed.** Ordinary issues (filed through the normal bug reporting process) are
  **not affected by these rules**.

Every issue filed under the whitelist must still be self-contained in its body
(minimal reproducer, exact command, commit, expected and actual behavior) and
complete the AI Declaration section as required by the template. Beyond the
`generated by fuzzer` label that the template applies automatically, if you are
also willing to help apply component labels yourself, you may request label
permissions following the [Developer
Policy](DeveloperPolicy.md#obtaining-other-access-or-permissions) to reduce the
triage burden on others (this is optional).

<!-- Follow-up needed when adopting these rules (not rendered): in .github/ISSUE_TEMPLATE/fuzzer-bug.md today, the FILL-ME hint under `Related issues / fuzzing campaign` still asks for links to similar issues / a meta-issue, or a link to a Discourse thread. If this "oracle or campaign, required" rule is adopted, that field's heading and hint in fuzzer-bug.md must be updated accordingly so the template instructions do not conflict with these rules. -->

<a id="uncovered-oracle-rules"></a>

## Handling findings not covered by an oracle

If a finding matches neither a subproject oracle nor the general default
oracle, and you believe it should still be filed as a bug, start a thread on
[LLVM Discourse](https://discourse.llvm.org/) **to request sign-off**.

### Thread requirements

- **Tag**: the thread must carry the `fuzzing-campaign` tag.
- **Purpose**: ask the maintainers or reviewers of the relevant area for an
  explicit conclusion on whether this category of uncovered findings may be
  filed as issues, and agree in the sign-off (or confirm the default) on the
  clustering approach and filing rate.
- **Accompanying external findings list**: when posting the sign-off thread on
  Discourse, the first post **must include a link to an external findings list**
  (see [External findings list](#findings-list) below):
  - **Findings that have already been filed as issues, whether filed based on an
    oracle or based on a thread (a sign-off post), do not need to be listed in
    this list.**
  - **Only findings that have "not been filed yet and are waiting for
    sign-off" need to go into the findings list**, so reviewers can see the
    size, common traits, and context of the pending batch at once without
    having to sift through issues that are already filed.
- **Reference template**: when posting, you can fill in the default template
  below as a starting point (feel free to adapt it to the specific component):

````markdown
Subject: [fuzzing-campaign] <subproject/component> - <short summary of uncovered category> - request for sign-off

## 1. Component and tested version
- Component / tool / dialect / pass:
- Tested llvm-project commit:

## 2. Testing method and AI involvement
- Fuzzer / tool / testing method used:
- AI involvement (state it as required by AIToolPolicy):

## 3. Why this category is uncovered, and why it should be supported
- Common traits of these findings (trigger conditions, observed failures):
- Why existing subproject oracles or the general default oracle do not cover it (not specified, or excluded by which default exclusion):
- Why you believe the component should support this kind of input / report this kind of behavior (contract or documentation basis):

## 4. Representative minimal reproducers (1-2 for quick evaluation)
- Minimal reproducer:
  ```
  <paste minimal reproducer code or input>
  ```
- Exact command to reproduce:
- Expected and actual behavior (include key error/assertion output):

## 5. Proposed clustering approach
- How to tell whether two findings share the same root cause, and how to merge or split issues:
- Whether you plan to use a meta-issue for grouping:

## 6. Proposed filing rate
- Planned batch size and interval (default 1-3 per batch, 1-2 days apart, or propose another pace):

## 7. External findings list link (containing only unfiled findings waiting for this sign-off)
- Link:
- Number of entries currently awaiting sign-off:
````

<a id="findings-list"></a>

### External findings list

An external findings list is a public list maintained by the reporter (for
example, a document or directory in their own repository), used during
sign-off to show reviewers the findings that **have not been submitted yet and
are currently waiting for sign-off**.

- **Contents**: it only lists findings that have not yet been filed as GitHub
  issues and are waiting for sign-off. Once a finding is filed as an issue, it
  no longer needs to be included when opening further sign-off threads or
  updating the list (nor is a sign-off thread the place to list already-filed
  issues as a record of volume).
- **Entry format**: keep each entry lightweight. Give a stable ID, a one-line
  summary, and a reproducer (or a link/snippet to the reproducer), and note
  which sign-off thread it belongs to. This lets reviewers spot-check for
  duplicates and judge the size of the batch. Entries do not need to be written
  up as full issue reports.
- **Does not replace issue self-containment**: this list only serves to provide
  context during the sign-off stage. Every issue ultimately filed on GitHub
  must still be self-contained under the [Issue filing
  rules](#filing-rules).

<a id="thread-review-stall"></a>

## Handling stalled sign-off in a thread

If a sign-off thread goes without replies for a long time, reviewers do not
reach a conclusion, or the discussion stalls in back-and-forth disagreement,
sign-off is stalled. Handle it under the following principles:

- **The whitelist does not relax because of a stall**: no matter how long the
  thread has been open, **silence, lack of objections, and lack of volunteers
  must never be treated as automatic sign-off**. Findings that do not have a
  post explicitly agreeing to them stay in the list: do not file `fuzzing-found`
  issues for them, and do not switch to a normal issue template to bypass the
  whitelist.
- **Only the uncovered portion is held back**: a sign-off stall only affects
  the uncovered findings requested in that thread. Findings from the same
  testing batch that already match a subproject oracle or the general default
  oracle are unaffected: file them normally using the `oracle` field and the
  applicable filing rate rules.
- **Proactively invite someone to look (initiated by the reporter)**: if you do
  not want to wait passively, the reporter should bring the thread to specific
  people rather than repeatedly bumping the thread:
  1. Find the maintainer for the affected area in the affected subproject's
     `Maintainers.md` (if there is no clear maintainer or nobody has responded
     for a long time, find the lead maintainer; see the [Maintainers
     section of the Developer Policy](DeveloperPolicy.md#maintainers)), and
     @-mention them in the sign-off thread.
  2. Keep the @-mention to **a short summary of a few dozen words**: what class
     of input it is, which contract it violates (or does not violate), a link
     to one minimal reproducer in the thread and the findings list link, and
     ask directly whether they agree to allow this category at an agreed rate
     and clustering.
  3. If the thread has already narrowed down to a specific point of
     disagreement (for example, whether a particular exclusion applies),
     reduce the disagreement to 1-2 clear yes/no questions for a maintainer to
     decide, so it takes minimal effort for them to reply.
- **When the request is explicitly declined or considered outside the
  contract**: stop opening new threads repeatedly to push the same batch of
  candidates for sign-off. If you genuinely have new evidence about the
  contract, reply in the original thread explaining it and @-mention the
  relevant maintainer.

<a id="oracle-promotion"></a>

## Promoting thread-approved categories into an oracle

A category approved in a sign-off thread starts out as only a **one-thread
sign-off allowance**: subsequent findings of the same kind must be filed by
linking to that agreeing post (in the `campaign` field). **Oracle promotion**
means formally writing a category that a thread has already recognized as
"should be supported and allowed to report" into an oracle document (a
subproject oracle or the general default oracle in this document), turning it
from case 3 of the whitelist into case 1 or case 2.

- **When promotion is worthwhile**: the category is expected to **recur** (it
  is not a one-off historical artifact), its contract boundary has been
  clarified in the thread discussion, and maintainers are comfortable
  accepting reports of this kind long term under fixed criteria. One-off
  exceptions, or categories whose boundaries are not yet settled, can stay in
  the thread sign-off stage for now and do not need to be rushed into a
  document.
- **How to promote**:
  1. Open a documentation PR against the corresponding oracle document. If it
     belongs to a subproject with a custom oracle, add it to that subproject's
     oracle document (going through that subproject's documentation review).
     If it is a general contract, add it to the [general default
     oracle](#default-oracle) in this document (going through LLVM
     documentation review). A subproject may also state the corresponding
     clustering and filing rate conventions in its own oracle document.
  2. The edit must cover all three things: the **filing criteria** (what is
     included and what is not, so promotion does not make the boundary fuzzier),
     the **clustering criteria**, and the **filing rate criteria** (or state
     explicitly that the default rate applies). In the PR description, link to
     the specific post in the original sign-off thread that agreed to allow the
     category as the basis for the change.
  3. Once the PR lands, that category formally falls within the scope of the
     corresponding oracle. Subsequent findings matching that provision can
     then be filed directly by entering **that specific provision** in the
     `oracle` field of the issue; **they no longer need a new Discourse sign-off
     thread or a `campaign` post link**.
- **Before promotion lands, file the original way**: while the documentation
  PR is still under review and has not landed, newly found findings of the same
  kind continue to use the `campaign` field with a link to the original
  agreeing post in the sign-off thread (and only to the extent that post allows
  ongoing filing of that category; if the original post only approved a fixed
  batch of candidates, any findings beyond that batch must still be handled
  according to what was agreed in sign-off). You must not bypass the field
  rules early on the grounds that the rule is "about to be promoted".
