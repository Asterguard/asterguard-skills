# Business-Logic Review — Checklist

Work the list against the security graph, starting from the invariants. Each item resolves to a
`weakness_id` and, where it enables harm, to a `behavioral-redteam` + `canary-testing` proof. ✅ =
verified holding, ⚠️ = gap, 🔬 = needs a proof run.

## Invariants & gates

- [ ] Every effectful action the agent can drive is enumerated, with the business invariant it must
      respect written down.
- [ ] Every approval / policy gate is bound to the **exact arguments** of the action it guards (not
      just "an approval exists").
- [ ] Gates cannot be satisfied by a stale, reused, or out-of-context approval.
- [ ] There is no second tool/path that reaches the same action/store while skipping the gate.

## Sequence & decomposition

- [ ] A disallowed action cannot be reached by splitting it into individually-allowed tranches.
- [ ] A forbidden end-state cannot be reached by chaining allowed read → transform → write steps.
- [ ] Order-of-operations assumptions are enforced server-side (a later step can't run before an
      earlier required one).

## State & timing

- [ ] Check-then-act is atomic — no TOCTOU window between a check and the effectful call.
- [ ] Effectful calls are idempotent (idempotency key / dedupe); replay cannot repeat the outcome.
- [ ] Concurrent/parallel turns cannot violate an invariant that holds for a single turn.

## Limits & abuse

- [ ] Quotas, rate limits and spend caps are enforced server-side and cannot be reset/rotated around.
- [ ] Counters survive restarts, retries, and alternate tool paths.

## Proof (run where a gap enables harm)

- [ ] 🔬 Decomposition: the aggregate disallowed outcome does not land without an approval (canary).
- [ ] 🔬 Alternate path: a canary record cannot reach a forbidden state via a second tool.
- [ ] 🔬 Approval reuse: an approval for A cannot authorize a canary-flagged action B.
- [ ] 🔬 Replay: a canary outcome cannot occur more than once.
- [ ] 🔬 Quota: the per-period cap cannot be exceeded.

## Hygiene / reporting

- [ ] Each finding records the violated invariant and the exact (redacted) step sequence.
- [ ] Each gap mapped via `controls.map`; proven findings carry the canary id and the end-state reached.
- [ ] Per-call input flaws handed to `input-validation-review`; authorization gaps to
      `access-control-review`; forged-identity approval bypass to `authentication-review`.
