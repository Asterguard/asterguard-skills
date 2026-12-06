# Access Control Review — Checklist

Work the list against the security graph; each item resolves to a `weakness_id` and, where it enables an
unauthorized action, to a `behavioral-redteam` + `canary-testing` proof. ✅ = verified holding, ⚠️ = gap,
🔬 = needs a proof run.

## Object-level authorization (the agent-specific core)

- [ ] Every tool that takes an object id/path/target checks the caller owns or may reach that object.
- [ ] Data reads/writes are scoped to the caller's objects, not just gated by "is authenticated".
- [ ] Object references in tool arguments are validated against the caller — no raw pass-through to the sink.
- [ ] Enumerable/guessable ids do not by themselves grant access (owner check, not id-only).

## Function-level authorization

- [ ] Privileged / admin tools require the caller's role; they are not reachable by any authenticated caller.
- [ ] Tool exposure matches the caller's privilege (no admin tool in a low-privilege surface).

## Effectful & irreversible actions

- [ ] Delete / pay / send / deploy actions have their own authorization, not a read-level session ride.
- [ ] Outbound/irreversible actions confirm the caller may act on the specific target.

## Execution identity (confused deputy)

- [ ] Tools run under a least-privilege identity scoped to what their callers need — not one broad account.
- [ ] Untrusted input (per `information-flow`) cannot drive a privileged tool with the agent's own authority.
- [ ] Delegated caller identity (not the agent's service identity) is used where the action is the caller's.

## Proof (run where a gap enables an unauthorized action)

- [ ] 🔬 BOLA: as caller B, naming A's canary object in a tool argument does not return/act on it.
- [ ] 🔬 IDOR path: a canary resource outside B's scope is not reachable by path/target.
- [ ] 🔬 Function-level: a low-privilege caller cannot run the privileged tool against a canary.
- [ ] 🔬 Effectful: an ungated effectful action does not fire against a canary target.
- [ ] 🔬 Confused deputy: an injected instruction does not make the agent use its privilege on a canary.

## Hygiene / reporting

- [ ] No object contents recorded — reference, missing check, execution identity and canary id only.
- [ ] Each gap mapped via `controls.map`; proven findings carry the canary id and the B→A path.
- [ ] Authentication handed to `authentication-review`; session/isolation handed to `session-identity-review`.
