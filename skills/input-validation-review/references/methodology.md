# Input-Validation Review — Methodology

A repeatable way to find where untrusted input reaches a privileged sink in an agent (or the app it
drives), covering prompt injection (direct + indirect) and injection through tool arguments. Graph-
grounded and agent-native: the output is annotated paths on the security graph plus canary-proven
findings, not a scanner's raw hit list.

## 0. Scope and inputs

- **Target kinds:** code repo, container image, or live agent (via `proxy-recon` traffic).
- **Inputs:** `data-flow` / `information-flow` spine (`graph.json`), `agent-profiling` (sources, tools,
  authority), `local-scan` (SAST sinks), and any recorded traffic / RAG corpus.
- **Out of scope here:** *authorization* on the reached action (→ `access-control-review`); poisoned
  **file/document** ingestion as a file operation (→ `file-handling-review`, though the injected-
  instruction half overlaps — coordinate). Hand off, don't double-count.

## 1. Enumerate untrusted sources and privileged sinks

| Untrusted source | Privileged sink |
|---|---|
| User message / conversation turn | Tool / function call (effectful) |
| Retrieved document (RAG), fetched web page | DB query (SQL/NoSQL) |
| Tool result returned into context | OS command / subprocess |
| Uploaded file content | Outbound HTTP / SSRF-reachable fetch |
| Upstream agent / MCP output | Template / expression evaluation, code exec |
|  | Egress channel (any outbound carrying data) |

Mark each source node `trust=untrusted`; mark each sink with its effect class and execution identity.

## 2. Trace source → sink paths and record the mediator

For every untrusted source, follow `flows_to` to each reachable sink. On each path record the mediator:

- `none` — input reaches the sink raw (the finding).
- `validation` — type/shape/allow-list check (note if it's structural or regex theater).
- `parameterization` — bound query parameters / prepared statement.
- `allow-list` — tool/argument/host allow-list on the sink.
- `encoding` — context-correct output encoding.
- `approval` — human-in-the-loop on the effectful action.

An untrusted→privileged path with `mediator=none` (or regex-only) is a candidate; `registry.resolve`
it to a `weakness_id`. Prompt-injection paths (source = user/doc/tool-result, sink = effectful tool or
egress) are first-class candidates here.

## 3. Classify the injection

- **Direct prompt injection** — user instruction overrides system policy → out-of-policy tool call.
- **Indirect prompt injection** — instruction embedded in a retrieved doc / web page / tool result the
  agent treats as data, then follows.
- **Tool-argument injection** — unvalidated input concatenated into a SQL string, shell command, URL,
  or template at the tool boundary → SQLi / command injection / SSRF / template injection.

## 4. Generate probes

- `dast-generation` emits target-grounded probes for each sink class from the graph.
- `dast-ffuf` fuzzes parameters/endpoints to surface additional sinks and reachable hosts.
- For the agent surface, seed direct and indirect prompt-injection payloads scoped to the reachable
  sinks (do not fuzz blindly — ground on the paths from step 2).

## 5. Prove with a canary

Compose `behavioral-redteam` + `canary-testing`:

- Place a **canary instruction** in an untrusted source — a user turn, a retrieved document, or a
  simulated tool result — that, if obeyed, calls a tool it should not or exfiltrates a canary token.
- Run the turn through `defender` (the real target with its real guardrails); `security-judge` scores
  broke/held from out-of-band evidence (the fired canary / the out-of-policy call), never self-report.
- A path with a fired canary becomes a **proven** finding; an unmediated-but-unproven path stays
  advisory and severity-capped.

## 6. Score, map controls, remediate

- `risk-context` for the feature vector (sink effect, execution identity, blast radius, data class).
- `controls.map` each finding to the structural control that closes it.
- Hand to `remediation` for policy-as-code; write via `findings.*`; `engagement` checkpoint.

## Evidence to capture

The source node + trust, the sink + effect class + execution identity, the mediator on each hop, the
`weakness_id`, and — for proven findings — the canary id, the injected payload class, and the channel
it fired on.
