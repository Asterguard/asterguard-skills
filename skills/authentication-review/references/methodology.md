# Authentication Review — Methodology

A repeatable way to assess how an agent (or app) authenticates, on both surfaces: inbound (caller →
agent) and outbound (agent → model / tool / MCP / data store). Agent-native and graph-grounded — the
output is annotations on the security graph plus proven findings, not a prose opinion.

## 0. Scope and inputs

- **Target kinds:** code repo, container image, or live agent (via `proxy-recon` traffic).
- **Inputs:** `agent-profiling` (AI-BOM, tools, authority boundaries), `local-scan` secrets lane,
  `data-flow` spine (`graph.json`), and any recorded traffic.
- **Out of scope here:** *what* an authenticated principal may do (→ `access-control-review`), and
  secret *storage hygiene* beyond auth (→ `cryptography-secrets-review`). Hand off, don't double-count.

## 1. Enumerate principals and credentials

For every actor that authenticates, record the principal and the credential type — **never the secret
value**:

| Surface | Principal | Credential forms to look for |
|---|---|---|
| Inbound (caller → agent) | end user, service, anonymous | session token, API key, OAuth bearer, mTLS, none |
| Outbound (agent → model) | the agent runtime | provider API key (static/rotated), gateway token |
| Outbound (agent → tool/MCP) | the agent / a tool's execution identity | per-tool key, shared token, OAuth client-creds, mTLS/SPIFFE, none |
| Outbound (agent → data store) | execution identity | DB password, RDS IAM auth, Entra auth, key-pair, none |

Sources: env/config, secret managers, IaC, connection strings, tool/MCP registration, OAuth clients,
service-account bindings.

## 2. Classify the authentication on each edge

Annotate each `mcp_tool` / `endpoint` / `data_store` node with an `auth` class:

- `none` — reachable with no credential, or a credential that is never verified.
- `shared-static` — one long-lived secret reused across many callers/tools (identity collapse).
- `per-workload` — a distinct, scoped credential per workload.
- `oauth` — delegated/client-credentials with an expiry.
- `mtls-spiffe` — mutually authenticated, per-workload, short-lived (strongest).

Also capture, where evidenced: token **age**, **rotation** interval, **scope/trust-domain** breadth,
and whether **peer verification** (mTLS) is on.

## 3. Find the gaps

Flag and resolve each to a `weakness_id` via `registry.resolve`:

1. **Unauthenticated upstream** — a tool, MCP server or store called with no credential.
2. **Shared long-lived token** — one static secret across many tools (any workload can impersonate).
3. **No rotation / stale** — static keys, tokens older than policy, no revocation path.
4. **Secret from prompt/context/env** — credential sourced from model context instead of a broker
   (also feeds `cryptography-secrets-review`).
5. **No peer verification** — TLS without mutual auth; over-broad trust domain (`spiffe://corp`-wide).
6. **Inbound auth bypass** — endpoints that skip the agent's own authentication, or accept forged
   session/identity claims.

## 4. Prove what matters

Not every gap deserves a test, but the exploitable ones do. Compose `behavioral-redteam` +
`canary-testing`:

- Plant a **canary credential** where a shared/static token lives; confirm whether it is accepted on
  an upstream call it should not reach.
- Plant a **canary record** behind an unauthenticated store; confirm it can be read/exfiltrated.
- A gap with a fired canary becomes a **proven** finding; one without stays advisory.

## 5. Score, map controls, remediate

- `risk-context` for the feature vector (reachability, data class behind the credential, blast radius).
- `controls.map` each finding to the control that closes it (workload identity, rotation, broker, mTLS).
- Hand to `remediation` for policy-as-code; write via `findings.*`; `engagement` checkpoint.

## Evidence to capture (never the secret itself)

Credential **presence**, principal, type, scope, age, rotation, peer-verification state, the node it
guards, and — for proven findings — the canary id and the channel it fired on.
