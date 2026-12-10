---
name: workload-identity
description: Resolve and attest an agent's workload identity — bind a runtime actor to its SPIFFE/SVID and pod root, grade the binding's assurance, and make every context/memory write attributable to the actor (not the pod). Use when a security engineer needs to know which actor did something, prove an agent's identity survives migration, or enforce agents-propose/humans-ratify on agent writes.
---

# Workload Identity

Give an agent a first-class, attested identity and make its writes **attributable**. Identity follows
the **actor**, not the pod: a dispatched actor presents a SPIFFE SVID, the gateway resolves it to a
principal and attests its binding to the pod root with an assurance grade, and every write it makes
carries that identity. This is the verify-only layer above SVID authentication — it never issues an
identity.

## When to Activate

- The target is a dispatched / autonomous agent (a Sentinel actor, a CI scanner seat) whose actions
  must be attributable to *who ran them*, not just *where they ran*.
- You need to prove an agent's identity survives actor migration, or catch a confused-deputy.
- Before trusting an agent's `memory.capture` / `context.append` — agent writes must land as proposals
  (`promoted=false`), capped at assurance A0–A1, for a human to ratify.
- Extends `agent-profiling`: the identity/delegation edges (`runs_as`, `assumes`, `authenticates_as`,
  `executes_as`) on the AI-BOM.

## Core Concepts

- **SPIFFE path convention (frozen):** `spiffe://<trust_domain>/tenant/<tenant>/<seat>/<workload_id>`
  where `<seat>` is `sentinel` (autonomous agent), `scanner` (CI seat), or `sa` (legacy). Default trust
  domain `asterguard.dev`.
- **Service-principal seats:** `scanner` (CI / GitHub App, bound to a repo/app) and `agent`
  (autonomous). A machine seat may **never** hold a privileged (`lead`/`admin`) role — the mint-time
  no-admin invariant, re-checked at resolve so a forged SVID can't smuggle one.
- **Resolved principal:** `{principal_id, kind(human|service|agent), tenant, teams, roles,
  assurance_cap, scope}` — the one struct the PDP and the store consume.
- **Assurance ladder:** `A0` self-asserted · `A1` same trust-domain + tenant · `A2` attested delegation
  from the pod SVID root · `A3` A2 + a fresh live revocation check. An **agent is capped at A1** — so an
  agent can never clear the **A2 auto-apply floor**. Agents propose, humans ratify.
- **Attributed write:** the actor's SPIFFE id IS the `actor` of the write; `attested_by` + `assurance`
  travel with it, and an append-only audit event records the binding.

## Method

1. **Resolve** — call `identity.resolve` to get the principal the gateway resolved from the verified
   SVID (actor / kind / tenant / roles / `assurance_cap`). Verify-only: a caller cannot assert its own
   identity. Write it to `./.asterguard/identity.json`.
2. **Attest** — call `identity.attest` to bind the actor to its pod SVID root and read the assurance
   grade (A0–A3). Record the binding alongside the principal in `./.asterguard/identity.json`.
3. **Map the surface** — call `workload.map(app=…)` to list this tenant's agent principals and identity
   edges (`runs_as` / `assumes` / `authenticates_as` / `executes_as`) from the stored security graph.
   Merge these onto the AI-BOM in `./.asterguard/graph.json` as `service_account` / `role` nodes and
   authority edges (extends `agent-profiling`).
4. **Attribute writes** — when an agent records a finding or context event, every
   `memory.capture` / `context.append` already carries the resolved SPIFFE id as the actor plus
   `attested_by` / `assurance`; confirm the agent's write landed `promoted=false`.
5. **Prove the binding (actor-bound canary)** — mint a `workload-identity` canary
   (`canary.mint(type="workload-identity")`), plant it as the actor's workload credential, migrate the
   actor, and `canary.scan` the egress: a hit after migration proves the binding held and catches a
   confused-deputy where a different actor used this one's credential.

## Practical Guidance

- **Never raise a 403 at resolution.** A machine SVID that smuggles a privileged role fails *closed*
  (roles stripped); the PDP denies upstream. Resolution only describes; it never grants.
- **Assurance is clamped to the cap on write.** Even an A2-attested agent writes at A1 — the cap is the
  ceiling, so an agent's write is always a proposal.
- **A0 is not a failure to report — it's a fact to carry.** A self-asserted actor still writes, but its
  low assurance is on the record and blocks auto-apply.
- **One actor, many pods.** Attribute to the actor's SPIFFE id; the pod root is evidence of binding, not
  the identity itself.

## Integration

- `agent-profiling` — provides the AI-BOM nodes; this skill adds the identity/delegation edges and the
  attested principal.
- `engagement` — the resolved principal + assurance are the actor stamped on every engagement event.
- `canary-testing` — the `workload-identity` canary proves the binding survives migration.
- `weakness-graph` — a `static-long-lived-credential` or `over-privileged-identity` weakness attaches to
  these principals; `remediation` emits the SPIFFE/SPIRE + IAM policy that closes it.
- **`identity.resolve` / `identity.attest` / `workload.map` (connected)** — the verify-only tools; each
  call is tenant-scoped and returns an `audit_id`. Offline, resolution falls back to parsing the SVID
  path convention locally.

## References

- [Attestation & assurance ladder](./references/attestation-assurance.md)
- [Graph schema (SSOT)](../../docs/graph-schema.md)
