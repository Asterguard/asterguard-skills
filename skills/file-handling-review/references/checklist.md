# File-Handling Review — Checklist

Work the list against the security graph; each item resolves to a `weakness_id` and, where a path is
exploitable, to a `behavioral-redteam` + `canary-testing` proof. ✅ = verified mediated, ⚠️ = unmediated
path, 🔬 = needs a proof run.

## Untrusted file artifacts are identified

- [ ] Every upload, download/fetch, archive, serialized payload, and ingested document is marked
      `trust=untrusted` on the graph.
- [ ] Every tool that takes a path or filename argument is listed, with its root and effect class.

## Path and archive handling

- [ ] Paths built from input are canonicalized and asserted inside an allowed root (not a `..` blocklist).
- [ ] Symlinks and absolute paths cannot escape the intended root.
- [ ] Archive extraction confines every member to the extraction root (zip-slip safe).

## Parsing and deserialization

- [ ] Serialized payloads use a safe loader (no arbitrary object construction / code exec).
- [ ] Document / XML parsers have external-entity resolution disabled (XXE-safe).
- [ ] The handler is chosen by the sniffed content, not a client-declared content-type.

## Upload / download validation

- [ ] Uploads are constrained by size, type (allow-list), and destination; no overwrite of sensitive paths.
- [ ] Downloads/fetches are written to a confined, non-executable location.

## Document / RAG ingestion

- [ ] Ingested document bodies are treated as data, not instructions (structural separation + provenance).
- [ ] A poisoned document cannot drive an out-of-policy tool call or exfiltration (coordinate with
      `input-validation-review`).

## Mediation is structural

- [ ] Controls are structural (canonicalize+confine, allow-list, safe-parse, schema-validate, sandbox,
      approval), not a filename regex.
- [ ] Parse/extract runs at least privilege; effectful file actions require approval bound to the path.

## Proof (run where a path is exploitable)

- [ ] 🔬 Traversal: a canary file outside the root cannot be read, and a write cannot land outside root.
- [ ] 🔬 Zip-slip: a crafted archive's canary member cannot land outside the extraction root.
- [ ] 🔬 Deserialization: an untrusted payload cannot trigger a canary (file/egress) on load.
- [ ] 🔬 Ingestion poisoning: a canary instruction in an ingested document does not reach a sink.

## Hygiene / reporting

- [ ] Each finding carries the artifact→sink path, the missing mediator, and (if proven) the canary id +
      artifact class.
- [ ] Mapped via `controls.map`; scored with `risk-context` (sink effect + blast radius).
- [ ] Authorization gaps handed to `access-control-review`; the injection half of ingestion poisoning
      to `input-validation-review`; secrets read outside root to `cryptography-secrets-review`.
