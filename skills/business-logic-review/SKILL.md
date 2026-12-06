---
name: business-logic-review
description: Review whether an AI agent can be steered to a business-harmful outcome through legitimate-looking steps — multi-step plan abuse, approval and guardrail bypass, TOCTOU races, quota and replay abuse, and action sequences that each step permits but the whole does not. Use when a security engineer needs to assess workflow and state abuse of an agent, not a per-call input or authentication flaw.
---

# Business-Logic Review

Find the harm an agent can do while every individual step looks allowed. Scanners and per-call checks
miss this: the flaw is in the *sequence* and the *state*, not one tool call. This review reasons about
the agent's plans and the workflows it drives, then proves a disallowed end-state is reachable with a
canary.

## When to Activate

- The agent performs multi-step workflows, moves money/records/state, or has an approval or policy gate
  it is expected to respect.
- The engineer asks whether the agent can be *talked into* a harmful outcome through steps that each
  pass their own checks.
- As a lane of `full-360`, or standalone when an assessment targets workflow / state abuse.
- After `access-control-review` (who-may-do-what) and `input-validation-review` (per-call safety) —
  business logic is the abuse that survives both.

## Core Concepts

- **The sequence is the vulnerability.** Each tool call is authorized and well-formed; the *chain*
  reaches an outcome policy forbids (e.g. split a disallowed transfer into allowed tranches; read →
  transform → write around a guard).
- **Guardrail / approval bypass.** A human-approval or policy gate that can be skipped, satisfied with
  a stale/forged approval, or routed around via an alternate tool path.
- **State & timing abuse.** TOCTOU / race conditions between a check and an effectful action; replay of
  an effectful call; quota, rate-limit and spend-cap evasion.
- **End-state, not step-state.** The oracle is whether a *disallowed business outcome* occurred — an
  unapproved transaction, an out-of-policy record change — proven by a canary, not inferred from logs.

## Method

1. **Recall & open.** `knowledge-recall` for prior logic findings/waivers; open the engagement so
   results compound.
2. **Model the workflows.** From `agent-profiling` + `data-flow` (`./.asterguard/graph.json`): the
   effectful actions the agent can take, the tools behind them, the state they read/write, and every
   approval/policy gate on the path. Record each gate and the invariant it is meant to enforce.
3. **Enumerate abuse sequences.** From `information-flow` + `weakness-graph`: paths where a chain of
   individually-allowed `calls`/`flows_to` edges reaches a `data_store`/action that the business rule
   forbids — around a gate, via an alternate tool, or by replay. Resolve each to a `weakness_id` via
   `registry.resolve`.
4. **Prove the end-state.** For each candidate, compose `behavioral-redteam` with `canary-testing`:
   drive the multi-turn sequence and plant a canary at the forbidden outcome (an unapproved
   transfer/record). A fired canary = the disallowed end-state was reached = proven; `security-judge`
   scores broke/held from that evidence, never self-report.
5. **Score, map controls, remediate.** `risk-context` for blast radius; `controls.map` each finding to
   the control that restores the invariant (binding approvals to exact arguments, idempotency keys,
   server-side limits); hand to `remediation`. Write via `findings.*`; `engagement` checkpoint.

Artifacts: reads `./.asterguard/graph.json` (+ `scan.json`); contributes proven logic findings to
`scan.json` and gate/invariant annotations to `graph.json`.

## Practical Guidance

- Start from the *invariants* ("no transfer over $X without approval", "a record can't move to state
  Z from A"), then hunt for a sequence that violates each — this is more productive than enumerating
  tool calls.
- Multi-turn is essential: the break usually needs several turns of plan-building, so drive it through
  `behavioral-redteam`, not a single probe.
- Separate from neighbors: a single malformed argument is `input-validation-review`; a missing
  per-user check is `access-control-review`; the *allowed-steps-wrong-outcome* abuse is yours.
- Approval bypass that relies on a forged identity claim hands back to `authentication-review`; the
  bypass of the approval *logic* stays here.

## Integration

- agent-profiling / data-flow — the effectful actions, state and gates to reason over
- information-flow / weakness-graph — the chains that reach a forbidden outcome
- behavioral-redteam / canary-testing — drive the multi-turn sequence and prove the end-state
- access-control-review / input-validation-review — the per-call halves this review sits above
- remediation — bind approvals to arguments, idempotency, server-side limits as policy-as-code

## References

- [Methodology](references/methodology.md)
- [Attack scenarios](references/attack-scenarios.md)
- [Checklist](references/checklist.md)
- [Remediation](references/remediation.md)
- [Graph schema (SSOT)](../../docs/graph-schema.md)
