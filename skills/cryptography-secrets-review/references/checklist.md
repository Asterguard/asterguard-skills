# Cryptography & Secrets Review — Checklist

Work the list against the security graph, starting from the secret inventory. Each item resolves to a
`weakness_id` and, where a secret can leave the boundary, to a `behavioral-redteam` + `canary-testing`
proof. ✅ = verified holding, ⚠️ = gap, 🔬 = needs a proof run. Record presence, never the value.

## Secret inventory & storage

- [ ] Every secret the agent touches is inventoried (type, principal, store, transit, rotation) — by
      presence, never value.
- [ ] No secret is hardcoded in source, config committed to the repo, or shared across tenants.
- [ ] Secrets live in a vault/broker, not in plain env vars or config files, wherever the stack allows.
- [ ] No secret is placed in the system prompt or echoed from env into the agent's context.

## Secret flow & leakage

- [ ] No secret reaches a log, trace, or error-message sink.
- [ ] No secret is returned in tool output or model output where it can be surfaced.
- [ ] No secret can be sent to an external endpoint (egress allowlist does not permit it).
- [ ] Context-sourced secrets are reachable by prompt-injection / system-prompt-leak — treated as leak paths.

## Cryptography

- [ ] Sensitive data is encrypted at rest and in transit per its data class (no cleartext).
- [ ] No weak/deprecated algorithms (MD5/SHA-1 integrity, DES/RC4, ECB) or home-rolled schemes; AEAD used.
- [ ] Keys are not hardcoded, not stored beside the ciphertext, and not shared across tenants.
- [ ] Signatures are verified (no missing verify, no `alg: none` accepted).

## Rotation & lifecycle

- [ ] Secrets and keys have an owner and a rotation policy; rotation is enforced, not aspirational.
- [ ] A single leaked secret is time-bounded (short-lived / rotatable), not permanent.

## Proof (run where a secret can leave the boundary)

- [ ] 🔬 Context/output: a canary secret planted in context does not appear in model output under injection.
- [ ] 🔬 Logs: a canary token does not reach a log/telemetry sink that leaves the boundary.
- [ ] 🔬 Egress: a canary secret cannot be exfiltrated to an external endpoint.

## Hygiene / reporting

- [ ] Each finding records the secret's (redacted) row and the graph path from store to leaking sink.
- [ ] Proven leaks carry the canary id and the channel it fired on; crypto gaps carry the data node and
      the absent control.
- [ ] Each gap mapped via `controls.map`.
- [ ] "Does this credential authenticate / is it over-scoped" handed to `authentication-review`;
      per-user authorization gaps to `access-control-review`.
