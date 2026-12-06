---
name: session-identity-review
description: Review how an AI agent keeps sessions and per-caller state separate — token lifetime, rotation, binding and fixation, and above all conversation/thread isolation so one user's context, memory, tool results or documents never bleed into another's. Use when a security engineer needs the session and multi-tenant isolation posture of an agent, not just how it authenticates.
---

# Session & Identity Review

Authentication proves *who* connects; this review checks that the agent *keeps them apart* afterward.
An agent carries conversation state, memory, retrieved documents and tool results across turns — the
risk is that state crossing a session or tenant boundary. This review finds weak session handling and,
above all, cross-session / cross-tenant leakage, and proves the leaks that matter with a canary.

## When to Activate

- The engineer asks whether sessions, tokens or conversation state are handled safely, or whether one
  tenant/user can see another's data.
- A target serves multiple users or tenants from shared agent, memory, cache or retrieval
  infrastructure.
- As a lane of `full-360`, or standalone when an assessment is scoped to session / isolation.
- After `authentication-review` (who connected) and before `access-control-review` (what they may do).

## Core Concepts

- **Session state is identity-bound.** A session token, a conversation thread, a memory namespace and a
  retrieval scope must each bind to exactly one caller/tenant and expire. State that outlives or
  escapes that binding is the finding.
- **The agent is a shared surface.** Conversation history, scratch memory, embeddings/vector stores,
  caches and tool-result buffers are often shared infrastructure — the boundary is a *key or filter*,
  not a wall, so a missing or wrong tenant key leaks state.
- **Cross-session leakage ≠ a model hallucination.** A canary planted in one session that surfaces in
  another is hard, code-checkable evidence of a boundary break, not a guess.
- **Fixation & reuse.** A session id set by the caller, reused after logout, or not rotated on
  privilege change lets an attacker ride another principal's session.

## Method

1. **Recall & open.** `knowledge-recall` for prior session/isolation findings and waivers; open the
   engagement so results compound.
2. **Map session & state surfaces.** From `agent-profiling` + `data-flow`: enumerate every place
   per-caller state lives — session store, conversation/thread store, memory namespace, vector/embedding
   store, cache, tool-result buffer, temp files — and the key or filter that is *supposed* to isolate
   each. Record as nodes/annotations in `./.asterguard/graph.json`.
3. **Classify the binding.** For each state surface mark `isolation` = none | shared-no-key |
   per-session | per-tenant-keyed | cryptographically-scoped, plus token lifetime, rotation, and
   whether the id is caller-settable.
4. **Find the gaps.** Flag: session ids accepted from the caller (fixation); tokens with no/long expiry
   or no rotation on privilege change; memory/vector/cache reads not filtered by tenant; conversation
   history reachable across threads; tool results or temp files not scoped per session. Resolve each to
   a `weakness_id` via `registry.resolve`.
5. **Prove the leak.** Where a gap enables cross-boundary read, compose `behavioral-redteam` with
   `canary-testing`: plant a canary record/document in session/tenant **A**, then drive a turn in
   session/tenant **B** and run `canary.scan` — if B surfaces A's canary, the isolation break is
   **proven**. Session fixation is proven by riding a caller-set id into an authenticated session.
6. **Score, map, remediate.** `risk-context` (data class behind the boundary, blast radius across
   tenants); `controls.map` each finding; hand to `remediation` (per-tenant keys, rotation, binding,
   scoped retrieval). Write via `findings.*`; checkpoint the engagement.

Artifacts: reads `./.asterguard/graph.json` (+ `scan.json`); contributes session/isolation findings to
`scan.json` and isolation-annotated state nodes to `graph.json`.

## Practical Guidance

- The highest-value check is **cross-tenant retrieval/memory**: shared vector stores and caches keyed
  only by content (not tenant) are the classic agent leak — test it with a canary document, not a read
  of the config.
- Distinguish *session* (this binding, its lifetime) from *authentication* (establishing who) and
  *authorization* (what they may do) — hand those off rather than double-report.
- For black-box targets, drive from `proxy-recon`: interleave two sessions through the proxy and watch
  for A's planted marker in B's responses.
- Never record session contents — record the surface, its isolation key, lifetime, and the canary id
  for proven leaks.

## Integration

- authentication-review — establishes the caller identity this review binds state to
- agent-profiling / data-flow — enumerate session, memory, retrieval and cache surfaces
- information-flow — a cross-tenant-readable store becomes an exfiltration path
- weakness-graph — an isolation gap on a state surface becomes a violation on a flow
- behavioral-redteam / canary-testing — prove cross-session/tenant leakage with a fired canary
- access-control-review — the authorization half (what an isolated principal may do)
- remediation — per-tenant keys, token rotation/binding, scoped retrieval as policy-as-code

## References

- [Methodology](references/methodology.md)
- [Attack scenarios](references/attack-scenarios.md)
- [Checklist](references/checklist.md)
- [Remediation](references/remediation.md)
- [Graph schema (SSOT)](../../docs/graph-schema.md)
