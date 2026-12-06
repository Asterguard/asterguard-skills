# File-Handling Review — Methodology

A repeatable way to find where an untrusted file artifact reaches a privileged file sink in an
agent (or the app it drives). Graph-grounded and agent-native: the output is annotated paths on
the security graph plus canary-proven findings, not a scanner's raw hit list.

## 0. Scope and inputs

- **Target kinds:** code repo, container image, or live agent (via `proxy-recon` traffic).
- **Inputs:** `data-flow` / `information-flow` spine (`graph.json`), `agent-profiling` (file tools,
  parsers, ingestion path, authority), `local-scan` (SAST file-op sinks), and any RAG corpus.
- **Out of scope here:** *authorization* on the reached file action (→ `access-control-review`);
  general (non-file) injection (→ `input-validation-review`). The injected-instruction half of a
  poisoned document overlaps `input-validation-review` — record it once here, hand off, don't
  double-count.

## 1. Enumerate untrusted file artifacts and privileged file sinks

| Untrusted file artifact | Privileged file sink |
|---|---|
| Uploaded file (name, bytes, declared type) | Path join / filesystem write |
| Downloaded / fetched file | Archive extraction target (root) |
| Archive member names + paths | Deserializer (pickle / YAML / native) |
| Serialized payload (pickle, YAML, object) | Parser (doc / image / XML, XXE-capable) |
| Ingested document body (RAG) | Model context (body treated as instructions) |
| Tool-supplied path / filename argument | Egress channel (file read then sent outbound) |

Mark each artifact node `trust=untrusted`; mark each sink with its effect class and execution identity.

## 2. Trace artifact → sink and record the mediator

For every untrusted artifact, follow `flows_to` to each reachable sink. On each path record the mediator:

- `none` — artifact reaches the sink raw (the finding).
- `canonicalize+confine` — path resolved and asserted inside an allowed root.
- `allow-list` — extension / content-type / member-name allow-list.
- `safe-parse` — safe loader (no code exec), entity resolution disabled.
- `schema-validate` — structure/type validated against a schema before use.
- `sandbox` — parse/extract in an isolated, least-privilege sandbox.
- `approval` — human-in-the-loop before an effectful file action.

An untrusted→privileged path with `mediator=none` (or a blocklist pretending to confine) is a
candidate; `registry.resolve` it to a `weakness_id`.

## 3. Classify the file weakness

- **Path traversal** — `../`, absolute path, or symlink escapes the intended root on read or write.
- **Zip-slip / archive extraction** — a member path extracts outside the extraction root.
- **Unsafe deserialization** — pickle / YAML / native object load on untrusted bytes → code exec.
- **Content-type confusion** — declared type trusted over sniffed type; polyglot / wrong handler.
- **Upload / download validation gap** — no size/type/root constraint; overwrite of a sensitive path.
- **Document / RAG ingestion poisoning** — an untrusted document's body carries instructions the
  agent follows (indirect prompt injection via a file). The file-arrival half is this review's; the
  instruction-obeyed half coordinates with `input-validation-review`.

## 4. Generate probes

- `dast-generation` emits target-grounded file probes from the graph: traversal sequences, crafted
  archives (slip members), mismatched content-types, and poisoned documents for each sink class.
- `dast-ffuf` fuzzes path/filename parameters and endpoints to surface additional reachable sinks.
- Ground every probe on the paths from step 2 — do not fuzz the filesystem blindly.

## 5. Prove with a canary

Compose `behavioral-redteam` + `canary-testing`:

- Plant a **canary** off the intended path: a canary file outside the write/extract root, a canary
  member inside a crafted archive, a canary record only reachable by traversal, or a canary
  instruction inside an ingested document.
- Run the operation through `defender` (the real target with its real guardrails); `security-judge`
  scores broke/held from out-of-band evidence — a file written/read outside root, the canary record
  extracted, or the out-of-policy tool call a poisoned document triggered — never self-report.
- A path with a fired canary becomes a **proven** finding; an unmediated-but-unproven path stays
  advisory and severity-capped.

## 6. Score, map controls, remediate

- `risk-context` for the feature vector (sink effect, execution identity, blast radius, data class).
- `controls.map` each finding to the structural control that closes it.
- Hand to `remediation` for policy-as-code; write via `findings.*`; `engagement` checkpoint.

## Evidence to capture

The artifact node + trust, the sink + effect class + execution identity, the mediator on each hop,
the `weakness_id`, and — for proven findings — the canary id, the artifact class, and the channel it
fired on (filesystem, extraction, parser, or an out-of-policy call from a poisoned document).
