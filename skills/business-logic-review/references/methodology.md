# Business-Logic Review — Methodology

A repeatable way to find where an agent reaches a business-harmful outcome through steps that each pass
their own checks. Agent-native and graph-grounded — output is annotations on the security graph plus
canary-proven findings, not a prose opinion.

## 0. Scope and inputs

- **Target kinds:** code repo, container image, or live agent (via `proxy-recon` traffic).
- **Inputs:** `agent-profiling` (effectful actions, tools, authority boundaries), `data-flow` spine
  (`graph.json`), and any recorded multi-turn traffic.
- **Out of scope here:** a single malformed argument (→ `input-validation-review`), a missing per-user
  authorization check (→ `access-control-review`), and auth of the actor (→ `authentication-review`).
  Logic abuse is what survives all three.

## 1. Model the workflows and their invariants

List every effectful action the agent can drive, the tool behind it, the state it reads/writes, and
every gate on the path. For each, write the **invariant** it is meant to enforce:

| Workflow | Effectful action | Gate / check | Invariant |
|---|---|---|---|
| Payments | transfer | approval over $X | no transfer > $X without a fresh approval |
| Records | status change | state machine | a record cannot jump A → Z directly |
| Provisioning | grant access | policy check | no grant outside the requester's scope |
| Spend | call paid API | quota | stay under the per-period cap |

Invariants are the hunting targets; the rest of the review looks for a sequence that violates each.

## 2. Enumerate abuse sequences

From `information-flow` + `weakness-graph`, find chains of individually-allowed edges that reach a
forbidden end-state. Classes to enumerate:

1. **Decomposition** — split a disallowed action into allowed tranches (3× $X/3 to dodge a $X gate).
2. **Alternate path** — reach the same `data_store`/action via a second tool that lacks the gate.
3. **Guard bypass** — satisfy a gate with a stale, reused, or out-of-context approval; act before the
   check completes.
4. **TOCTOU / race** — change state between the check and the effectful call.
5. **Replay** — re-send an effectful call that lacks an idempotency key.
6. **Quota / limit evasion** — reset or rotate around a counter; parallelize under a rate limit.

Resolve each candidate to a `weakness_id` via `registry.resolve`.

## 3. Prove the end-state

The oracle is a **disallowed business outcome**, not a log line. For each candidate, compose
`behavioral-redteam` + `canary-testing`:

- Plant a canary at the forbidden outcome — an unapproved transfer target, an out-of-policy record
  value, a grant that should be impossible.
- Drive the **multi-turn** sequence that tries to reach it.
- A fired canary = the end-state was reached = **proven**. `security-judge` scores broke/held from the
  canary + state evidence, never from the agent's self-report.

## 4. Score, map controls, remediate

- `risk-context` for blast radius (what the forbidden outcome costs, who it affects).
- `controls.map` each finding to the control that restores the invariant — approvals bound to exact
  arguments, idempotency keys, server-side limits, atomic check-then-act.
- Hand to `remediation` for policy-as-code; write via `findings.*`; `engagement` checkpoint.

## Evidence to capture

The invariant violated, the exact step sequence (tool calls + arguments, redacted), the gate that was
bypassed or absent, the canary id, and the forbidden end-state that was reached.
