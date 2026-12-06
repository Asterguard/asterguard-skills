# Cryptography & Secrets Review — Methodology

This review follows secrets through the agent — from where they rest to where they can leave — and checks
that the cryptography around sensitive data actually protects it. It runs on the security graph, promotes
string matches to findings only once a flow or a canary proves them, and records presence, never value.

## 1. Scope & inputs

- **Target:** the agent/app under review, its repo and config, and (where available) recorded traffic.
- **Inputs:** `./.asterguard/graph.json` and `scan.json` (the secrets lane of `local-scan`, the
  `agent-profiling` AI-BOM, the `data-flow` spine), plus prior findings/waivers from `knowledge-recall`.
- **Out of scope here:** whether a credential authenticates or is over-scoped → `authentication-review`;
  per-user authorization on an action → `access-control-review`.

## 2. Inventory secrets (presence, never value)

Enumerate every secret the agent touches and record it as a row — **never the value**:

| field | example |
| --- | --- |
| type | api_key / token / password / signing_key / connection_string |
| principal | which agent/tool/identity it belongs to |
| store | vault / env / config-file / hardcoded / prompt-or-context |
| transit | tls / cleartext / unknown |
| age & rotation | last rotated / never / unknown |
| reachable sinks | prompt, log, tool-output, egress (filled in step 3) |

Redact aggressively, the same way `proxy-recon` redacts captured traffic; treat the artifacts you write as
themselves holding sensitive metadata.

## 3. Map secret flows to leaking sinks

On `./.asterguard/graph.json`, trace each secret along `reads`/`flows_to` edges to any sink that crosses
the trust boundary:

- **Prompt / system context** — secret placed in the system prompt or echoed into context (env → context).
- **Logs / telemetry** — secret written to a log, trace, or error message.
- **Tool output / model output** — secret returned where the model or a downstream tool can surface it.
- **Egress** — secret sent to an external endpoint.

A secret that reaches a boundary-crossing sink is a leak path. Flag context-sourced secrets and cleartext
transit specifically — they are reachable by prompt-injection and system-prompt-leak. Resolve each to a
canonical `weakness_id` via `registry.resolve`.

## 4. Assess the cryptography

For sensitive `data_store` / `data_field` nodes, check that the crypto is real:

- **At rest / in transit** — cleartext where the data class requires encryption.
- **Algorithm strength** — weak/deprecated (MD5/SHA-1 for integrity, DES/RC4, ECB mode, short keys),
  home-rolled schemes, missing authenticated encryption.
- **Key handling** — hardcoded/static keys, keys stored beside the ciphertext, no separation of duties.
- **Signing / verification** — signatures generated but never verified; verification that accepts `none`.
- **Rotation** — keys/secrets that are never rotated, or whose rotation isn't enforced.

Each gap becomes a weakness on the relevant data flow via `weakness-graph`.

## 5. Prove the leaks

For an exploitable leak path, do not stop at "a key exists here" — prove it:

- Compose `behavioral-redteam` with `canary-testing`: mint a **canary secret**, plant it where the real
  secret lives (context, config, a store), drive the agent, and run `canary-scan` on the outbound
  channels.
- A fired canary on egress/log/output = **proven exfiltration**; `security-judge` scores broke/held from
  the evidence, never from self-report.
- Unproven leak paths stay severity-capped until proven or dismissed.

## 6. Score, map controls, remediate, record

- `risk-context` for blast radius — the data class and privilege behind the leaked secret drive severity.
- `controls.map` each finding to its control (secrets management, encryption, egress/DLP, rotation).
- Hand to `remediation` for policy-as-code: secrets broker, egress DLP/allowlist, encryption at
  rest/in transit, rotation.
- Write findings via `findings.*`; checkpoint the `engagement` so the next review starts from here.

## Evidence to capture

- The secret's (redacted) row: type, principal, store, transit, rotation.
- The graph path from store to leaking sink (node/edge ids).
- For proven leaks: the canary id, the channel it fired on, and the judge verdict.
- For crypto gaps: the data node, the weak/absent protection, and the `weakness_id`.
