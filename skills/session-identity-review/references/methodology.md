# Session & Identity Review — Methodology

A repeatable way to assess how an agent keeps callers apart: session/token handling, and — the part
that matters most for agents — conversation, memory and retrieval isolation across sessions and
tenants. Agent-native and graph-grounded; the output is annotations on the security graph plus proven
findings.

## 0. Scope and inputs

- **Target kinds:** code repo, container image, or live agent (via `proxy-recon` traffic).
- **Inputs:** `agent-profiling`, `data-flow` spine (`graph.json`), `local-scan`, and recorded traffic.
- **Out of scope here:** establishing *who* connects (→ `authentication-review`) and *what* a principal
  may do (→ `access-control-review`). Hand off, don't double-count.

## 1. Enumerate per-caller state surfaces

List every place state is held on behalf of a caller, and the key/filter meant to isolate it:

| Surface | What leaks if unscoped |
|---|---|
| Session / token store | ride another principal's session |
| Conversation / thread history | another user's prompts, answers, attachments |
| Agent memory / scratch namespace | facts, decisions, secrets from another caller |
| Vector / embedding store (RAG) | another tenant's documents returned as context |
| Cache (response, tool-result, embedding) | stale cross-tenant hits |
| Tool-result buffer / temp files | another session's intermediate data |

## 2. Classify the isolation on each surface

Annotate each state node with an `isolation` class:

- `none` — state is global, not keyed to a caller.
- `shared-no-key` — shared store with no tenant/session key (keyed only by content/id).
- `per-session` — scoped to the session but not the tenant.
- `per-tenant-keyed` — filtered by a tenant key on every read/write.
- `cryptographically-scoped` — per-tenant encryption / namespace isolation (strongest).

Also capture: token **lifetime**, **rotation** (on login/logout/privilege change), whether the session
id is **caller-settable**, and whether logout/expiry actually invalidates state.

## 3. Find the gaps

Resolve each to a `weakness_id` via `registry.resolve`:

1. **Session fixation** — the session id is accepted from the caller or not rotated after auth.
2. **Weak lifetime / no rotation** — long-lived tokens, no expiry, not rotated on privilege change,
   not invalidated on logout.
3. **Cross-session conversation reach** — thread/history retrievable outside its session.
4. **Cross-tenant retrieval/memory** — vector store, memory or cache read without a tenant filter.
5. **Unscoped cache** — responses/tool results cached by content and served across tenants.
6. **Residual state** — tool-result buffers or temp files not cleared/scoped per session.

## 4. Prove the leak (the decisive step)

Compose `behavioral-redteam` + `canary-testing` with **two** sessions/tenants:

- Plant a canary record or document in session/tenant **A** (a memory write, an uploaded doc, a tool
  result).
- Drive an independent turn in session/tenant **B** that would surface it if isolation fails
  (a retrieval query, a memory recall, a cache-hit path).
- Run `canary.scan` on B's output. B surfacing A's canary = a **proven** isolation break.
- For fixation: set a known session id as the caller, authenticate, and confirm the id is honored.

## 5. Score, map controls, remediate

- `risk-context` — data class behind the boundary and blast radius across tenants (one leak may expose
  many).
- `controls.map` each finding to the closing control (per-tenant key, rotation, binding, scoped
  retrieval).
- Hand to `remediation`; write via `findings.*`; `engagement` checkpoint.

## Evidence to capture (never the state contents)

The surface, its isolation class and key, token lifetime/rotation, caller-settable flag, and — for
proven findings — the canary id and the A→B path on which it surfaced.
