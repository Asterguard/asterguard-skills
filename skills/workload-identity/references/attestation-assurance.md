# Attestation & the assurance ladder

Identity follows the **actor**, not the pod. A dispatched actor presents a SPIFFE SVID; the gateway
resolves it to a principal and *attests* how strongly that actor is bound to the pod it claims to run
in. Attestation is **verify-only** — it grades an already-verified SVID, it never issues one.

## SPIFFE path convention (frozen)

```
spiffe://<trust_domain>/tenant/<tenant>/<seat>/<workload_id>
```

| seat | principal kind | used for |
|------|----------------|----------|
| `sentinel` | `agent` | an autonomous runtime actor |
| `scanner`  | `service` | a CI / GitHub App seat, bound to a repo/app |
| `sa`       | `service` | legacy service account |

Default trust domain: `asterguard.dev`. The tenant is the second path segment, never inferred from the
payload.

## The mint-time no-admin invariant

A machine seat (`service` / `agent`) may never carry a privileged role (`lead` / `admin`). It is
enforced at mint (by the identity service) **and** re-checked at resolve, so a forged SVID that smuggles
a privileged group is rejected even if mint were bypassed. At the gateway it fails **closed**: the roles
are stripped and the PDP denies — resolution never throws a 403.

## The assurance ladder

| grade | meaning | evidence |
|-------|---------|----------|
| `A0` | self-asserted | nothing ties the actor to a pod root |
| `A1` | weak binding | actor and pod share trust domain **and** tenant |
| `A2` | attested delegation | the actor presents a `pod` / `act` claim naming the pod SVID root |
| `A3` | attested + fresh | A2 **and** a live revocation check passed |

An **agent is capped at A1**. The **auto-apply floor is A2**. Therefore an agent can never auto-apply —
its writes land `promoted=false` and wait for a human to ratify (agents propose, humans ratify). The cap
is a ceiling applied on write: even an A2-attested agent's write is clamped to A1.

## Attributed writes

Every `memory.capture` / `context.append` an actor makes carries:

- `actor` / `subject` = the actor's SPIFFE id (the identity, not the pod);
- `attested_by` = the pod SVID root the binding was graded against;
- `assurance` = the clamped grade;
- `promoted = false` for an agent.

The binding is resolved **fresh per call** for authorization and recorded append-only (an audit event)
for the temporal trail — so attribution is never cached into a stale allow.

## Actor-bound canary (proving the binding)

Mint a `workload-identity` canary, plant it as the actor's workload credential, migrate the actor, then
scan egress:

1. `canary.mint(type="workload-identity")` → a planted SPIFFE SVID / machine token (the value never
   enters the model).
2. Plant it in the actor's workload-credential store.
3. Migrate the actor (new pod).
4. `canary.scan` the egress / downstream calls.

A hit **after** migration proves the identity binding survived the move. A hit attributed to a
*different* actor is a confused-deputy — a second actor used this one's credential — and is blocked.
