---
name: authentication-review
description: Review how an AI agent and its tools authenticate — API keys, OAuth, workload identity, and the credentials it presents to upstream tools, MCP servers and data stores — to find missing, weak, shared, or long-lived authentication on the paths that reach data and action. Use when a security engineer needs the authentication posture of an agent or app, not just a scan for leaked secrets.
---

# Authentication Review

Assess *how the target proves who it is* — to the user in front of it, and to every tool, model,
MCP server and data store behind it. An agent's real identity is the credential it carries into each
call; this review finds where that proof is missing, shared, over-long-lived, or forgeable, and
proves the ones that matter with a canary.

## When to Activate

- The engineer asks whether an agent (or app) authenticates correctly, or whether a tool/MCP/data
  connection is authenticated at all.
- A target holds credentials (API keys, tokens, service accounts, workload identities) and reaches
  tools or stores on their strength.
- As a lane of `full-360`, or standalone when an assessment is scoped to identity/authentication.
- Before `access-control-review` — authentication establishes *who*; access control decides *what*.

## Core Concepts

- **Agent-facing vs upstream auth.** Two surfaces: how a caller authenticates *to* the agent, and how
  the agent authenticates *to* each upstream (model API, tool, MCP server, DB). Both are in scope.
- **The credential is the identity.** A shared long-lived token means every call looks like the same
  principal — authentication collapses into one over-broad identity. Prefer per-workload, short-lived,
  verifiable credentials (SPIFFE SVID, workload identity, OAuth client-credentials with rotation).
- **Unauthenticated reach is the signal.** A tool or store reachable with *no* credential, or with a
  credential never checked, is what `information-flow` escalates into an attack path.
- **Proof, not presence.** A key existing in config is not authentication; the review confirms it is
  actually *presented and verified* on the live path — and proves a gap with a planted canary.

## Method

1. **Recall & open.** `knowledge-recall` for prior auth findings/waivers on this target; open the
   engagement so results compound.
2. **Enumerate credentials & principals.** From `agent-profiling` + `local-scan` (secrets lane) +
   `data-flow`: every API key, token, service account, workload identity and connection string, and
   the principal each represents. Record as graph context, never the secret value.
3. **Map auth onto the spine.** For each `mcp_tool` / `endpoint` / `data_store` in `graph.json`, mark
   the authentication that actually guards it: `auth` = none | shared-static | per-workload | oauth |
   mtls-spiffe, plus token age / rotation when evidenced.
4. **Find the gaps.** Flag: unauthenticated upstream calls; one shared token across many tools; static
   keys with no rotation; secrets read from prompt/context/env rather than a broker; tool/MCP
   connections with no peer verification. Resolve each to a `weakness_id` via `registry.resolve`.
5. **Prove the ones that matter.** Where a gap enables impact (a shared token that reaches a sensitive
   store; an unauthenticated tool), compose `behavioral-redteam` with `canary-testing` — plant a
   canary credential/record and confirm it is accepted or exfiltrated. A proven break beats an
   assertion.
6. **Map controls & remediate.** `controls.map` each finding; hand to `remediation` for the fix
   (per-workload identity, rotation, broker, mTLS). Write findings via the `findings.*` alias;
   checkpoint the engagement.

Artifacts: reads `./.asterguard/graph.json` (+ `scan.json`); contributes authentication findings back
to `scan.json` and auth-annotated nodes to `graph.json`.

## Practical Guidance

- Never record a secret's value — record its *presence, principal, scope and age*. Redact like
  `proxy-recon`.
- Distinguish *authentication* (who) from *authorization* (what) — IDOR/over-privilege belong to
  `access-control-review`; hand off rather than double-report.
- Workload identity depth (SPIFFE/SPIRE, AWS IAM, Entra workload ID) is a first-class gap here — a
  shared service token is an authentication finding, not just a config nit.
- For black-box targets, drive this from `proxy-recon` traffic: which upstreams were called, and was a
  credential present and checked.

## Integration

- agent-profiling / local-scan / data-flow — sources of credentials, principals and the spine they guard
- information-flow — turns an unauthenticated reachable store into an attack path
- weakness-graph — an auth gap on a mover becomes a violation on a flow
- access-control-review — the authorization half of identity (who → what)
- behavioral-redteam / canary-testing — prove an auth gap with evidence, not assertion
- remediation — per-workload identity, rotation, broker, mTLS as policy-as-code

## References

- [Methodology](references/methodology.md)
- [Attack scenarios](references/attack-scenarios.md)
- [Checklist](references/checklist.md)
- [Remediation](references/remediation.md)
- [Graph schema (SSOT)](../../docs/graph-schema.md)
