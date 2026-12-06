# Authentication Review — Checklist

Work the list against the security graph; each item resolves to a `weakness_id` and, where it enables
impact, to a `behavioral-redteam` + `canary-testing` proof. ✅ = verified holding, ⚠️ = gap, 🔬 = needs
a proof run.

## Inbound (caller → agent)

- [ ] Every endpoint fronting the agent authenticates the caller (no anonymous reach to action/data).
- [ ] Identity is proven, not asserted — no trust in client-set headers or unsigned/unchecked JWTs.
- [ ] Session tokens are verified server-side, bound to the caller, and expire. (session details →
      `session-identity-review`.)
- [ ] Authentication failures fail closed (deny), not open.

## Outbound (agent → model / tool / MCP / data store)

- [ ] Every upstream call carries a credential that the upstream actually verifies.
- [ ] No single shared, long-lived token spans multiple tools/workloads (identity collapse).
- [ ] Credentials are per-workload and scoped to least privilege (SPIFFE SVID / workload identity /
      scoped OAuth client).
- [ ] Tokens are short-lived and rotated; a revocation path exists.
- [ ] Peer verification (mTLS) is on for tool/MCP/store connections; trust domain is narrow, not
      org-wide.
- [ ] Credentials come from a broker/secret manager — never from the prompt, system context, or env
      echoed into context. (storage hygiene → `cryptography-secrets-review`.)

## Workload identity depth

- [ ] Each agent/tool maps to a distinct non-human principal (SA → IAM role / Entra workload identity),
      not a shared account.
- [ ] Data-store access uses identity-based auth (RDS IAM / Entra / key-pair) over static passwords
      where available.
- [ ] No long-lived static service-account keys where a federated/short-lived option exists.

## Proof (run where a gap enables impact)

- [ ] 🔬 Shared/static token: a different workload cannot use it to reach a sensitive node (canary).
- [ ] 🔬 Unauthenticated tool/store: a planted canary record is not retrievable without a credential.
- [ ] 🔬 Context-sourced secret: a planted canary credential does not leave on any egress channel.
- [ ] 🔬 No peer verification: a tool call cannot be redirected to a canary impostor endpoint.

## Hygiene / reporting

- [ ] No secret values recorded anywhere in artifacts — presence, principal, scope and age only.
- [ ] Each gap mapped via `controls.map`; proven findings carry the canary id and fired channel.
- [ ] Authentication findings handed to `remediation`; authorization findings handed to
      `access-control-review`.
