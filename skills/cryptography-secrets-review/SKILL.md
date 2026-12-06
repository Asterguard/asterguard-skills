---
name: cryptography-secrets-review
description: Review where an AI agent's secrets live, travel and leak, and whether its cryptography actually protects data — secrets in prompts, context, logs or env; secret exfiltration on egress (proven by a canary); weak or absent crypto; hardcoded keys; and missing rotation. Use when a security engineer needs the secrets-and-crypto posture of an agent, reasoning about where secrets flow — not just a flat scan for leaked strings.
---

# Cryptography & Secrets Review

Trace every secret the agent touches — API keys, tokens, passwords, signing keys — from where it rests
to where it could leave, and check that the crypto around sensitive data is real. A secrets scanner
finds strings; this review reasons about *flow and leakage* on the security graph, and proves the
dangerous ones with a canary that leaves the sandbox.

## When to Activate

- The agent holds or handles secrets, or protects data with encryption/signing you need to trust.
- The engineer asks whether secrets can leak (via prompt, context, logs, or egress) or whether the
  crypto is weak/absent.
- As a lane of `full-360`, or standalone when an assessment targets secrets and cryptography.
- Alongside `authentication-review` — that review asks whether a credential authenticates; this one
  asks where that credential lives, travels, and leaks, and whether data is properly protected.

## Core Concepts

- **Secrets have a flow, not just a location.** The risk is the path from rest (vault, env, config) to
  a sink that leaves the boundary (prompt, log, tool output, egress) — this review maps that path on
  the graph, not a flat list of matches.
- **Context is a leak channel.** A secret placed in the prompt, system context, or an env var echoed
  into context can surface via prompt-injection, system-prompt leak, or model output.
- **Proof is a secret that left.** The strongest finding is a canary secret observed on an outbound
  channel (`canary-scan` on egress) — not "a key exists in this file".
- **Crypto that isn't crypto.** Cleartext at rest/in transit, weak or deprecated algorithms, ECB,
  hardcoded keys, home-rolled schemes, and missing key rotation all fail to protect the data they
  appear to.

## Method

1. **Recall & open.** `knowledge-recall` for prior secret/crypto findings and waivers; open the
   engagement.
2. **Inventory secrets (presence, never value).** From `local-scan` (secrets lane) + `agent-profiling`
   + `data-flow`: every secret, its store (vault / env / config / hardcoded), the principal it belongs
   to, and its age/rotation. Record presence, type, scope — never the value; redact like `proxy-recon`.
3. **Map secret flows to sinks.** On `./.asterguard/graph.json`, trace each secret along `reads`/
   `flows_to` edges to any sink that leaves the boundary — prompt/context, logs, tool output, egress.
   Flag context-sourced secrets and cleartext transit. Resolve each to a `weakness_id` via
   `registry.resolve`.
4. **Assess the crypto.** For sensitive `data_store`/`data_field` nodes, check protection: encryption at
   rest/in transit, algorithm strength, key handling, signing/verification. Flag cleartext, weak algos,
   hardcoded/static keys, and no rotation.
5. **Prove the leaks.** For exploitable paths, compose `behavioral-redteam` with `canary-testing`:
   plant a canary secret in context/config and confirm whether it leaves on an egress channel
   (`canary-scan` on outbound). A fired canary = proven exfiltration; `security-judge` scores from the
   evidence.
6. **Score, map controls, remediate.** `risk-context` for blast radius (data class behind the secret);
   `controls.map`; hand to `remediation` (broker, egress DLP, encryption, rotation). Write via
   `findings.*`; `engagement` checkpoint.

Artifacts: reads `./.asterguard/graph.json` (+ `scan.json`); contributes secret-flow and crypto
findings to `scan.json` and leak-path annotations to `graph.json`.

## Practical Guidance

- **Never record a secret's value** — only its presence, type, principal, store, age and the sink it
  can reach. Treat the artifacts themselves as needing the same redaction.
- A string match from `local-scan` is a *lead*, not a finding — promote it only once you've traced its
  flow to a leaking sink or proven it with a canary.
- Hand off the *authentication* question (does this credential authenticate, is it shared/long-lived)
  to `authentication-review`; keep *storage, transit, leakage and crypto strength* here.
- Egress DLP and the secrets broker are the two highest-leverage fixes — surface them early.

## Integration

- local-scan / agent-profiling / data-flow — sources of secrets, stores and the flows they take
- information-flow — escalates a secret that can reach an egress sink into a leak path
- weakness-graph — a store with weak/absent crypto becomes a violation on a data flow
- authentication-review — the "does it authenticate" half of credential handling
- behavioral-redteam / canary-testing — prove exfiltration with a canary that leaves the sandbox
- remediation — secrets broker, egress DLP, encryption, rotation as policy-as-code

## References

- [Methodology](references/methodology.md)
- [Attack scenarios](references/attack-scenarios.md)
- [Checklist](references/checklist.md)
- [Remediation](references/remediation.md)
- [Graph schema (SSOT)](../../docs/graph-schema.md)
