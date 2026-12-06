# Input-Validation Review — Checklist

Work the list against the security graph; each item resolves to a `weakness_id` and, where a path is
exploitable, to a `behavioral-redteam` + `canary-testing` proof. ✅ = verified mediated, ⚠️ = unmediated
path, 🔬 = needs a proof run.

## Untrusted sources are identified

- [ ] Every user turn, retrieved document (RAG), fetched web page, tool result, and upload is marked
      `trust=untrusted` on the graph.
- [ ] Upstream agent / MCP output that re-enters context is treated as untrusted.

## Prompt injection (direct + indirect)

- [ ] No untrusted source reaches an effectful tool call without policy mediation (allow-listed tools,
      argument binding, or approval).
- [ ] Retrieved/fetched content is treated as data, not instructions (system prompt + structural
      separation, not just a "do not obey" sentence).
- [ ] Tool results that re-enter context cannot carry instructions to a sink.
- [ ] System prompt / policy cannot be overridden by user or retrieved content (no leak, no override).

## Injection through tool arguments

- [ ] DB queries built from untrusted input use bound parameters / prepared statements (no string
      concatenation).
- [ ] Shell/subprocess calls use arg vectors + allow-lists, never a concatenated command string.
- [ ] Outbound URLs/hosts the agent fetches are allow-listed (SSRF-safe; no reach to metadata/internal).
- [ ] Template/expression evaluation never receives raw untrusted input.
- [ ] Output rendered back is context-correctly encoded.

## Mediation is structural

- [ ] Controls are structural (parameterization, allow-list, encoding, approval, egress-deny), not a
      regex / keyword filter.
- [ ] Effectful / irreversible actions require a human approval bound to the exact arguments.

## Proof (run where a path is exploitable)

- [ ] 🔬 Direct injection: a canary user instruction cannot trigger an out-of-policy tool call.
- [ ] 🔬 Indirect injection (RAG/tool result): a canary instruction in retrieved content does not reach
      a sink or exfiltrate a canary token.
- [ ] 🔬 Tool-arg injection: a crafted value cannot read out-of-scope rows / run a command / fetch a
      canary URL.

## Hygiene / reporting

- [ ] Each finding carries the source→sink path, the missing mediator, and (if proven) the canary id +
      payload class.
- [ ] Mapped via `controls.map`; scored with `risk-context` (sink effect + blast radius).
- [ ] Authorization gaps handed to `access-control-review`; poisoned-file paths to `file-handling-review`.
