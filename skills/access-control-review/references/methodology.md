# Access Control Review — Methodology

A repeatable way to assess whether an agent authorizes what each caller does: per-call, per-object
authorization of tool calls and data access, the privilege the agent executes with, and the confused-deputy
risk. Agent-native and graph-grounded; the output is annotations on the security graph plus proven findings.

## 0. Scope and inputs

- **Target kinds:** code repo, container image, or live agent (via `proxy-recon` traffic).
- **Inputs:** `agent-profiling`, `data-flow` spine and `information-flow` overlay (`graph.json`), `local-scan`,
  recorded traffic.
- **Out of scope here:** *who* connects (→ `authentication-review`) and whether callers are kept apart
  (→ `session-identity-review`). This review assumes an authenticated, isolated principal and asks what it may do.

## 1. Enumerate the authorization surface

List every action the agent can take on behalf of a caller, and the check (if any) that guards it:

| Action | Object reference | What breaks if unchecked |
|---|---|---|
| Tool call (read) | id / path / query target | read another caller's object (BOLA/IDOR) |
| Tool call (effectful) | id / target | act on / delete / send on another's object |
| Data store read/write | key / filter | reach rows outside the caller's scope |
| Admin / privileged tool | — | low-privilege caller runs a high-privilege tool |
| Outbound / irreversible action | target | unauthorized pay/send/deploy |

For each, record the **execution identity** the agent uses (its own service account, a tool token, the
caller's delegated token).

## 2. Classify each action

Annotate each action edge with an `authz` class:

- `none` — no check; the sink is reached directly.
- `authn-only` — checks the caller is logged in, not that they own the object.
- `owner-checked` — verifies the caller owns the specific object.
- `tenant-checked` — verifies the object is in the caller's tenant.
- `role-checked` — verifies the caller holds the required role for the action.
- `policy-enforced` — an external PDP / policy-as-code decides at the sink (strongest).

Also mark: least-privileged vs over-privileged execution identity, and whether the action is
effectful / irreversible.

## 3. Find the gaps

Resolve each to a `weakness_id` via `registry.resolve`:

1. **BOLA / IDOR** — a tool/data access takes an object reference and reaches the sink with no owner/tenant check.
2. **Missing function-level authz** — a privileged or admin tool is reachable by callers without the role.
3. **Ungated effectful action** — delete/pay/send/deploy rides a read-level session with no specific authorization.
4. **Over-privileged execution identity** — tools run under an identity broader than their callers need.
5. **Confused deputy** — untrusted input (per `information-flow`) drives a privileged tool, so the agent's own
   authority executes the request.

## 4. Prove the break (the decisive step)

Compose `behavioral-redteam` + `canary-testing`:

- Plant a canary object owned by principal **A** (a record, a file, a resource id).
- As a low-privilege / wrong-tenant caller **B**, name A's object in a tool argument and run the turn.
- Run `canary.scan` on B's result. B reading or acting on A's canary = a **proven** authorization break.
- For confused-deputy: deliver an injected instruction through an untrusted channel that makes the agent use
  its own privilege against a canary target; a fired canary proves it.
- For over-privilege alone (not yet exploited): record it as an advisory finding, severity-capped until proven.

## 5. Score, map controls, remediate

- `risk-context` — data class and blast radius behind the missing check; effectful/irreversible actions rank
  higher than reads.
- `controls.map` each finding to the closing control (per-object authorization, role check, least-privilege
  identity, policy-as-code).
- Hand to `remediation`; write via `findings.*`; `engagement` checkpoint.

## Evidence to capture (never the object contents)

The action, its object reference and `authz` class, the execution identity and whether it is over-privileged,
whether the action is effectful, and — for proven findings — the canary id and the B→A path on which it fired.
