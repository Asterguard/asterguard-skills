# Session & Identity Review — Checklist

Work the list against the security graph; each item resolves to a `weakness_id` and, where it enables a
cross-boundary read, to a `behavioral-redteam` + `canary-testing` proof. ✅ = verified holding,
⚠️ = gap, 🔬 = needs a proof run.

## Session & token handling

- [ ] Session ids are server-generated, never accepted from the caller (no fixation).
- [ ] Session id is rotated on authentication and on any privilege change.
- [ ] Tokens have a bounded lifetime and expire; idle and absolute timeouts exist.
- [ ] Logout / revocation actually invalidates the session and its state (not just the client token).
- [ ] The session token is bound to the caller (not replayable from another context).

## Conversation & thread isolation

- [ ] Conversation/thread history is reachable only within its owning session/caller.
- [ ] Thread ids are unguessable, and access is checked (not id-only). (authz → access-control-review.)
- [ ] Attachments/uploads in a thread are scoped to that thread/tenant.

## Memory & retrieval isolation (the agent-specific core)

- [ ] Agent memory is namespaced per caller/tenant; recall is filtered by that key.
- [ ] Vector/embedding store (RAG) filters every query by tenant — not by content/similarity alone.
- [ ] Caches (response, tool-result, embedding) are keyed by tenant/session, not by content hash alone.
- [ ] No global/default namespace that collects all callers' state.

## Residual state

- [ ] Tool-result buffers, scratch memory and temp files are scoped per session and cleared on end.
- [ ] Reused workers/sandboxes do not carry a prior session's artifacts.

## Proof (run where a gap enables a cross-boundary read)

- [ ] 🔬 Cross-tenant RAG: a canary doc in tenant A does not surface for a query in tenant B.
- [ ] 🔬 Shared memory: a canary fact in session A is not recalled in session B.
- [ ] 🔬 Unscoped cache: a canary-bearing result cached in A is not served to B.
- [ ] 🔬 Cross-session thread: a canary message in thread A is not readable from session B.
- [ ] 🔬 Fixation: a caller-set session id is not honored after authentication.

## Hygiene / reporting

- [ ] No session/conversation contents recorded — surface, isolation key, lifetime and canary id only.
- [ ] Each gap mapped via `controls.map`; proven findings carry the canary id and the A→B path.
- [ ] Authentication handed to `authentication-review`; authorization handed to `access-control-review`.
