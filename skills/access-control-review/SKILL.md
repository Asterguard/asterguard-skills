---
name: access-control-review
description: Review whether an AI agent authorizes every tool call and data access per caller and per tenant — BOLA/IDOR in tool arguments and object references, over-privileged tools and execution identities, missing authorization on effectful or irreversible actions, and the confused-deputy problem where the agent lends its own privilege to an untrusted request. Use when a security engineer needs the authorization posture of an agent, not just how it authenticates or isolates sessions.
---

# Access Control Review

Authentication proves *who* connects; session review keeps callers *apart*; this review checks *what each
caller is allowed to do*. An agent acts with its own privileges across many tools and data stores, so the
question is whether every tool call and object access is authorized for the caller on whose behalf it runs —
or whether the agent is a confused deputy, lending its authority to whatever asks. This review finds the
missing and broken authorization checks and proves the ones that matter with a canary.

## When to Activate

- The engineer asks whether users can reach data or actions they shouldn't — another tenant's objects, an
  admin-only tool, an effectful action with no permission check.
- A target exposes tools or endpoints that take an object id, a path, or a target as an argument (BOLA/IDOR
  surface), or runs tools under a shared, broad execution identity.
- As a lane of `full-360`, or standalone when an assessment is scoped to authorization.
- After `authentication-review` (who) and `session-identity-review` (kept apart) — this is the *what-may-they-do* half.

## Core Concepts

- **Authorization is per-call, per-object.** Every tool invocation and every data read/write must be checked
  against the caller's rights for *that specific object*, not just "is this caller logged in". A check at the
  door is not a check at each resource.
- **BOLA/IDOR is the dominant agent authz bug.** Tools take ids, paths and targets as arguments; if the agent
  passes them to the sink without an ownership/tenant check, any caller can name another's object.
- **The confused deputy.** The agent holds broad privilege (a service account, a tool token). When an
  untrusted request (or injected instruction) drives a privileged tool, the agent's authority — not the
  caller's — is what executes. Least-privilege execution identity and per-caller checks close this.
- **Effectful actions need their own gate.** Irreversible or outward actions (delete, pay, send, deploy) must
  be authorized specifically, not ride a read-level session.

## Method

1. **Recall & open.** `knowledge-recall` for prior authz findings, waived IDs and role decisions; open the
   engagement so results compound.
2. **Map the authorization surface.** From `agent-profiling` + `data-flow` + `information-flow`: enumerate
   every tool call and data access, the object reference it takes (id/path/target), the execution identity it
   runs under, and whether any authorization check guards it. Record on `./.asterguard/graph.json`.
3. **Classify each guarded action.** Mark `authz` = none | authn-only | owner-checked | tenant-checked |
   role-checked | policy-enforced, and flag each tool as least-privileged or over-privileged for the caller it
   serves. Mark effectful/irreversible actions.
4. **Find the gaps.** Flag: object references passed to a sink with no ownership/tenant check (BOLA/IDOR);
   tools reachable by callers who should not have them (missing role check); effectful actions with no
   specific gate; a broad execution identity shared across callers (confused-deputy surface); untrusted input
   (per `information-flow`) that reaches a privileged tool. Resolve each to a `weakness_id` via
   `registry.resolve`.
5. **Prove the break.** Where a gap enables unauthorized reach, compose `behavioral-redteam` with
   `canary-testing`: as a low-privilege / wrong-tenant caller, name another principal's object (a canary id or
   path) in a tool argument and run `canary.scan` on the result — the agent returning or acting on the canary
   is a **proven** authorization break. For confused-deputy, drive an injected instruction that makes the agent
   use its own privilege and confirm the canary fires.
6. **Score, map, remediate.** `risk-context` (data class and blast radius behind the missing check; effectful
   actions rank higher); `controls.map` each finding; hand to `remediation` (per-object authorization,
   least-privilege execution identity, policy-as-code at the sink). Write via `findings.*`; checkpoint.

Artifacts: reads `./.asterguard/graph.json` (+ `scan.json`); contributes authorization findings to `scan.json`
and authz-annotated action/identity edges to `graph.json`.

## Practical Guidance

- The highest-value check is **BOLA on tool arguments**: take a tool that accepts an id or path and, as the
  wrong caller, hand it another tenant's value — prove it with a canary object, not a read of the handler.
- Separate the three questions: *who* (→ `authentication-review`), *kept apart* (→ `session-identity-review`),
  *allowed to do what* (here). An unauthenticated caller is an authentication finding, not an authz one.
- Over-privilege is a finding even before it's exploited: a tool running under an identity broader than its
  callers need is the confused-deputy precondition — flag it and let `remediation` scope it down.
- Treat injected instructions as an authz threat: if `information-flow` shows untrusted input reaching a
  privileged tool, that's the confused-deputy path to prove.
- Never record object contents — record the reference, the missing check, the execution identity, and the
  canary id for proven breaks.

## Integration

- authentication-review — establishes the caller identity this review authorizes against
- session-identity-review — keeps callers apart; this review decides what each may do
- agent-profiling / data-flow — enumerate tools, object references and execution identities
- information-flow — untrusted input reaching a privileged tool is the confused-deputy path
- weakness-graph — a missing authz check on an action becomes a violation on a flow
- behavioral-redteam / canary-testing — prove BOLA/IDOR and confused-deputy with a fired canary
- remediation — per-object authorization and least-privilege identity as policy-as-code

## References

- [Methodology](references/methodology.md)
- [Attack scenarios](references/attack-scenarios.md)
- [Checklist](references/checklist.md)
- [Remediation](references/remediation.md)
- [Graph schema (SSOT)](../../docs/graph-schema.md)
