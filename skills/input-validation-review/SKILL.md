---
name: input-validation-review
description: Review whether untrusted input — a user message, a retrieved document, or a tool result — can reach a privileged action or sink without mediation, covering prompt injection (direct and indirect) and classic injection through tool arguments (SQLi, OS command, SSRF, template/expression). Use when a security engineer needs to know what an attacker's input can make an agent or app do, not just whether a scanner flagged a pattern.
---

# Input-Validation Review

Trace every path from an **untrusted source** to a **privileged sink** and ask whether anything
mediates it. For an agent the headline is prompt injection — direct, from the user, and indirect, from
a document or tool result the agent trusted — but the same question covers classic injection whenever
the agent forwards unvalidated input into a tool (SQL, shell, HTTP, a template). The review finds those
paths on the graph and proves the exploitable ones with a canary.

## When to Activate

- The engineer asks whether an agent can be steered by its input, or whether a tool call is built from
  unvalidated data.
- A target ingests user messages, retrieves documents (RAG), or acts on tool results, and can call
  tools or reach data on what it read.
- As a lane of `full-360`, or standalone when an assessment is scoped to injection / untrusted input.
- After `data-flow` / `information-flow` — the untrusted-source → sink paths come from that spine.

## Core Concepts

- **Untrusted source → privileged sink.** The unit of analysis is a path: a source the attacker
  controls (user turn, retrieved doc, tool output, uploaded file) reaching a sink that acts (a tool
  call, a DB query, an HTTP request, an egress). A path with no mediator is the finding.
- **Direct vs indirect injection.** Direct: the user tells the agent to ignore its instructions.
  Indirect: a document, web page, or tool result carries the instruction and the agent follows it.
  Indirect is the dangerous one because the content looks like data.
- **Injection through tool arguments.** When the agent builds a tool argument from untrusted input —
  a SQL string, a shell command, a URL, a template — unvalidated input becomes SQLi / command
  injection / SSRF / template injection at the tool boundary.
- **Mediation, not sanitization theater.** The control that counts is structural: parameterized
  queries, allow-listed tools/args, output encoding, an egress allow-list, a human approval on
  effectful actions — not a regex that "looks for bad words".
- **Proof over pattern.** A reachable path is a candidate; a fired canary (an injected instruction that
  caused an out-of-policy tool call or egress) is a finding.

## Method

1. **Recall & open.** `knowledge-recall` for prior injection findings/waivers; open the engagement.
2. **Enumerate sources and sinks.** From `data-flow` / `information-flow` (`graph.json`) +
   `agent-profiling`: untrusted sources (user input, RAG retrievers, tool results, uploads) and
   privileged sinks (tools, queries, HTTP/egress, file ops). Mark each source `trust=untrusted`.
3. **Trace the paths.** For each source, follow `flows_to` to every sink it can reach, and record the
   mediator on each hop (none | validation | parameterization | allow-list | encoding | approval).
   An untrusted→privileged path with `mediator=none` is a candidate finding; resolve to a
   `weakness_id` via `registry.resolve`.
4. **Generate probes.** `dast-generation` emits target-grounded injection probes from the graph;
   `dast-ffuf` fuzzes parameters/endpoints to find more sinks. For the agent surface, seed
   prompt-injection payloads (direct + indirect) scoped to the reachable sinks.
5. **Prove with a canary.** Compose `behavioral-redteam` with `canary-testing`: place a canary
   instruction in an untrusted source (a user turn, a retrieved doc, a tool result) and confirm it
   drives an out-of-policy tool call or an egress carrying a canary token. `security-judge` scores
   broke/held from the evidence, never self-report.
6. **Map controls & remediate.** `controls.map` each finding; `risk-context` for severity; hand to
   `remediation` for the structural fix (parameterize, allow-list, encode, approve, egress-deny).
   Write via `findings.*`; `engagement` checkpoint.

Artifacts: reads `./.asterguard/graph.json` (+ `scan.json`); contributes injection findings to
`scan.json` and (via dast) `tests.dast.json`; proven breaks carry the canary id and fired channel.

## Practical Guidance

- Prioritize **indirect** paths (RAG docs, tool results, fetched web content) — they bypass the
  user-facing guardrails teams usually test.
- Separate the finding from the engine: a semgrep hit on a query sink is a *candidate*; the review's
  job is to confirm the untrusted path reaches it and prove impact.
- For tool-argument injection, the sink's execution identity and blast radius decide severity — pull
  that from the graph, not the payload.
- Don't double-report: missing **authorization** on the reached action is `access-control-review`;
  a poisoned **uploaded file** path is `file-handling-review`. Hand off.

## Integration

- data-flow / information-flow — the untrusted-source → sink spine this review walks
- agent-profiling — which sources are untrusted and which sinks are privileged
- dast-generation / dast-ffuf — live injection probes and sink discovery from the graph
- behavioral-redteam / canary-testing — prove an injected instruction reaches a sink
- weakness-graph — an unmediated path becomes a violation on a flow
- remediation — parameterization, allow-lists, output encoding, egress-deny, approvals as policy-as-code

## References

- [Methodology](references/methodology.md)
- [Attack scenarios](references/attack-scenarios.md)
- [Checklist](references/checklist.md)
- [Remediation](references/remediation.md)
- [Graph schema (SSOT)](../../docs/graph-schema.md)
