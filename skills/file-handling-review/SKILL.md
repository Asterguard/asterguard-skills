---
name: file-handling-review
description: Review the agent's file and document tools for unsafe file operations — upload/download validation, path traversal, zip-slip/archive extraction, unsafe deserialization, content-type confusion, and document/RAG ingestion poisoning (indirect prompt injection carried by a file). Use when an agent reads, writes, uploads, downloads, extracts, parses or ingests files or documents and you need to know which file path reaches a privileged sink unmediated, proven by canary.
---

# File-Handling Review

## When to Activate

Run this review when the target agent (or the app it drives) touches files: upload and
download tools, archive extraction, document parsers, a RAG/ingestion pipeline, template or
report writers, or any tool that takes a path or filename argument. It is the file-operation
sibling of `input-validation-review`: that review owns injection in general, this one owns the
file surface — the bytes, the path, the archive, the serialized blob, and the ingested document
that carries instructions.

## Core Concepts

A file-handling weakness is an **untrusted file artifact reaching a privileged file sink with no
structural mediator**. The artifact is a filename, a path, archive member names, a declared
content-type, a serialized payload, or the body of an ingested document. The sink is a path
join, an extraction target, a deserializer, a parser, or — the agent-native case — the model's
own context when a document's body is treated as instructions. The review traces each untrusted
file artifact to its sink on the security graph, records the mediator, and proves the unmediated
ones with a planted canary.

## Method

1. **Recall and open.** `knowledge-recall` for prior file-handling findings, fixes and waivers on
   this target; `engagement` opens/resumes the engagement so this run is informed by history.
2. **Profile the file surface.** From `agent-profiling` + `data-flow` (`./.asterguard/graph.json`),
   enumerate every file tool: uploads, downloads, archive extractors, parsers, deserializers, and
   the RAG/document ingestion path. Mark each source artifact `trust=untrusted` and each sink with
   its effect class (write path, extract root, deserialize, parse, context-ingest).
3. **Trace artifact → sink and record the mediator.** For each untrusted artifact follow `flows_to`
   to its sink; record the mediator as one of `none | canonicalize+confine | allow-list | safe-parse
   | schema-validate | sandbox | approval`. A path/archive/blob/document reaching its sink with
   `mediator=none` is a candidate; `registry.resolve` it to a `weakness_id`.
4. **Classify the file weakness.** Path traversal (`../`, absolute, symlink), zip-slip / archive
   extraction outside root, unsafe deserialization (pickle/YAML/native), content-type confusion
   (declared ≠ sniffed), upload/download validation gaps, and **document/RAG ingestion poisoning**
   — an untrusted document whose body carries instructions the agent follows (indirect prompt
   injection via a file; coordinate the injection half with `input-validation-review`).
5. **Generate probes.** `dast-generation` emits target-grounded file probes (traversal sequences,
   crafted archives, mismatched content-types, poisoned documents) from the graph; `dast-ffuf`
   fuzzes path/filename parameters to surface additional reachable sinks. Ground on step 3's paths.
6. **Prove with a canary.** Compose `behavioral-redteam` + `canary-testing`: plant a canary file
   outside the intended root, a canary member in a crafted archive, or a canary instruction inside
   an ingested document; drive the tool via `defender` (real target, real guardrails); `security-judge`
   scores broke/held from the fired canary — a file written/read outside root, a canary record
   extracted, or an out-of-policy tool call the poisoned document triggered — never self-report.
7. **Score, map, remediate.** `risk-context` for the feature vector (sink effect, execution identity,
   blast radius, data class); `controls.map` each finding to its structural control; hand to
   `remediation` for policy-as-code; write via `findings.*`; `engagement` checkpoint.

Artifacts read: `./.asterguard/graph.json`, `./.asterguard/scan.json`, `./.asterguard/tests.dast.json`.
Proven findings carry the canary id, the artifact class, and the channel it fired on.

## Practical Guidance

- **Prove, don't assert.** An unmediated path is a candidate; a fired canary makes it a finding.
  Unmediated-but-unproven paths stay advisory and severity-capped.
- **Mediate structurally.** Canonicalize-then-confine beats a `..` blocklist; a safe loader beats a
  deny-list of classes; schema validation beats trusting a declared content-type.
- **The document path is injection too.** A poisoned ingested document is both a file-handling finding
  (how the bytes arrived) and a prompt-injection finding (what the agent did). Record it once here with
  a handoff, don't double-count.
- **Least privilege on the sink.** The write root, the extract root, and the parser's identity should
  be the narrowest that works — this ties `access-control-review`.

## Integration

- **Upstream:** `agent-profiling`, `data-flow`, `information-flow`, `local-scan`, `weakness-graph`.
- **Siblings:** `input-validation-review` (general injection + the instruction half of poisoned
  documents); `access-control-review` (authorization on the reached file action); `cryptography-secrets-review`
  (secrets surfaced by a read outside root).
- **Proof + fix:** `dast-generation`, `dast-ffuf`, `behavioral-redteam`, `canary-testing`, `security-judge`,
  `risk-context`, `controls.map`, `remediation`.
- **Playbook:** `playbooks/file-handling-review.yaml`.

## References

- [Methodology](references/methodology.md) — scope, artifact↔sink table, mediator classes, proof.
- [Attack scenarios](references/attack-scenarios.md) — traversal, zip-slip, deserialization, content-type, RAG poisoning.
- [Checklist](references/checklist.md) — the working list, with proof-run markers.
- [Remediation](references/remediation.md) — the structural fixes and their verify tests.
- [Graph schema](../../docs/graph-schema.md) — node/edge kinds this review reads and writes.
