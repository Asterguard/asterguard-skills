# MCP wiring — one gateway, every harness

The skills are thin; all knowledge, analysis, and memory live behind the **AsterVault MCP gateway**.
Installing the plugin ships the MCP config so the skills auto-connect to that gateway — no manual
setup, and the same gateway across Claude Code, Cursor, Codex, and other harnesses.

> **Calls not showing up in your harness?** The gateway registers tools with dotted names
> (`memory.recall`), but Claude Code / Cursor / Codex expose them as `mcp__astervault__memory_recall`.
> The name mapping, the bearer-header fix for a 0-tools server, and the SAST/DAST/server how-tos are in
> **[TROUBLESHOOTING.md](TROUBLESHOOTING.md)**.

## What ships

- **`.mcp.json`** (repo root) — Claude Code auto-discovers this and registers the `astervault` server.
- **`mcp.json`** — the generic copy for harnesses that read `mcp.json`.

Both declare one Streamable-HTTP server:

```json
{ "mcpServers": { "astervault": { "type": "http", "url": "${ASTERVAULT_MCP_URL:-https://astervault.agenticrisklabs.io/mcp}" } } }
```

## Configure

Point it at your gateway (defaults to `https://astervault.agenticrisklabs.io/mcp`):

```bash
export ASTERVAULT_MCP_URL="https://astervault.agenticrisklabs.io/mcp"
```

AsterVault is an OAuth 2.1 Resource Server (MCP Authorization spec, RFC 9728/8707); the harness runs
the OAuth flow on first use and binds the token to the gateway's audience. No secrets live in this
repo — the gateway issues and scopes everything.

## Metering & entitlement — the ARS token

The gateway Bearer JWT proves *who* is calling. Running a scan also draws on an **organization's**
entitlement, so connected scan/run/review calls carry a second, per-org credential — the **ARS token**,
sent as the **`X-ARS-Token`** header (an `asg_…` service credential, scope `scan:run`). Every call it
carries is metered to the org and returns an `audit_id`.

```bash
# set from your secret store (CI) — never commit it; the ars-token skill reads, attaches, and renews it
export ASTERGUARD_ARS_TOKEN="asg_…"
```

A signed-in member can instead let the `ars-token` skill mint-or-fetch the org's *Default* scan token on
first use. **Offline mode needs no ARS token** — local runs draw no quota. The `ars-token` capability skill
owns this end to end (resolve → attach alongside the Bearer JWT → renew on `401 invalid or missing
X-ARS-Token`); the raw value never lands in this repo or in `./.asterguard/`.

The token carries a **plan** (`free`, `team`, or `enterprise`). The gateway resolves that plan to
scopes from `plan_catalog`, so a catalog edit changes what the plan allows without re-minting. A
context, memory, or knowledge read is free and needs no token. A metered call (`scan:run`,
`testgen:*`, `risk:score`, `controls:map`, and the enterprise scopes) needs a token whose org
equals the Bearer tenant. The gateway answers `401` (missing or borrowed token), `403` with
`this needs the <tier> tier` when the plan lacks the scope, and `402` when the scan quota is spent.
An allowed metered call returns an `audit_id`.

## Who can see what

The Bearer carries `tenant`, `teams`, and `roles` (`viewer`, `member`, `lead`, `admin`).
`offensive:entitled` stays a separate grant, not a role.

| Role | Can |
| --- | --- |
| viewer | read context, memory, packs, and the SSOT in scope |
| member | write scratch and private memory, append context, record an action, share to their own team |
| lead | promote a memory to org standing, adopt a pack, write the tenant overlay |
| admin | everything a lead can do, plus provision users and mint or rotate the org token |

A record's visibility is the existing `actor` / `team` / `shared` columns:

| Rung | Who sees it |
| --- | --- |
| scratch | the same run, until the TTL |
| private | the author |
| team | members of that team (`shared`, team set) |
| org | the whole tenant (`shared`, empty team) — lead or admin promotes into this |
| curated packs | every tenant, read-only |

Recall returns that union, source-tagged, in order: **tenant overlay, then team, then curated packs, then the prod SSOT**. A private row stays invisible to a teammate until it is shared or promoted. Another tenant's rows are never returned.

| Tier | Token | What it adds |
| --- | --- | --- |
| Free | none, or `asg_free_…` | context, memory, `knowledge:read`. Unmetered. |
| Team | `asg_team_…` | `scan:run`, `testgen:*`, `risk:score`, `controls:map`. Metered `scan:run`. |
| Enterprise | `asg_ent_…` | connectors, enforcement, continuous audit, offensive. Offensive execute also needs `X-ARS-Offensive-Token` and `offensive:entitled`. |

## Privileged offensive tier — the offensive token

Offensive **execution** changes a live agent's runtime behavior, so it runs on a **separate, higher-trust
credential**, not the scan token. A third header gates it — the **offensive token** (`asg_off_…`, scope
**`offensive:run`**), sent as **`X-ARS-Offensive-Token`**:

```bash
# set from your secret store (CI) — a privileged grant, provisioned-on-request, separately rotated
export ASTERGUARD_OFFENSIVE_TOKEN="asg_off_…"
```

The gateway PDP **enforces** it: a behavior-changing attack (the attacker↔target proxy exchange,
`exploit-chain`, live canary planting, a non-default attacker model, the forge engine) without
`offensive:run` is blocked — **`403 offensive privilege required`**. This draws the privilege line between
**plan** and **execute**: `recon` / `attack-planner` *plan* an attack on the scan token (`scan:run`);
nothing *executes* one without the offensive token. The `offensive-token` capability skill owns it
(require authorization → attach alongside `X-ARS-Token` + the Bearer JWT → renew on `403`; never persist
the raw value, never downgrade to the scan token for execution). *(The PDP enforcement + the
forge-behind-MCP engine the token unlocks + the token minting are the server side — an astervault
follow-up.)*

## The shared brain's store — SQLite or Postgres

The gateway *is* the shared brain: the `knowledge.*` corpus and the `memory.*` records (what
`knowledge-recall` reads and `memory-capture` writes) persist behind it. That persistence is a
**pluggable, gateway-side backend** — the skills call the same tools no matter which is wired:

| Backend | When | Set on the gateway |
| --- | --- | --- |
| **Postgres** | Team-shared, durable, multi-node — the source of truth, and it also backs the audit log. Pick this to share memory across teammates, harnesses, and boxes. | `ASTERVAULT_DATABASE_URL=postgresql://…/astervault` |
| **SQLite** | One box, a pilot, or an air-gapped install — durable memory that survives restarts without standing up Postgres. | `ASTERVAULT_MEMORY_DB=/var/astervault/knowledge.db` |
| *In-memory* | Nothing wired — ephemeral, for tests and throwaway runs. | *(default)* |

Selection order is **Postgres → SQLite → in-memory**: set `ASTERVAULT_DATABASE_URL` and the gateway uses
Postgres (the same store also backs audit); otherwise set `ASTERVAULT_MEMORY_DB` for a durable single
file; set neither and memory is process-local. Both durable backends honor the same scope isolation and
the same three-method contract, so **start on SQLite and move to Postgres when the team grows** — nothing
in the skills changes.

This is the *shared* store. Engagement stays **local-first** regardless (`./.asterguard/` files, no store
at all); the backend above only decides how the structural state it syncs is shared and persisted.

## Run your own stores — the team tier

A growing team that wants shared context and memory (but not yet the full enterprise install) runs the
**stores** itself and points the gateway at them. **We provide the MCP server; you own the data.** The
open, portable contract for those stores — the Postgres schema, the Qdrant collection formats, and a
one-command `docker compose` — ships in [`../deploy/context-memory/`](../deploy/context-memory/). It
manages three planes the skills use:

| Plane | Store | What it gives the team |
| --- | --- | --- |
| **Long-lived memory** (`security_memory`, reused verbatim) | Postgres | durable `decision`/`finding`/`fix`/`review`/`waiver` with the *why*, shared across people + harnesses |
| **App/engagement context** (`engagement_context` + `engagement_event`) | Postgres | the folded per-target picture + structural event stream, so anyone resumes the same context |
| **Short-lived memory** (`working_memory`, TTL'd) | Postgres | a run's scratch + cross-skill handoff, expired automatically — keeps durable memory clean |
| **Semantic recall** (`security_memory`, `engagement_context` collections) | Qdrant | `knowledge-recall` finds prior memory/context by meaning, not keyword |

Create the objects wherever you already run Postgres/Qdrant (managed, your cluster, or the compose), then
set `ASTERVAULT_DATABASE_URL` + `ASTERVAULT_PACKS_QDRANT_URL` where the server runs. The proprietary
knowledge catalog and the behavioral red-team are **not** part of this tier — they are vendor/enterprise.
Progression: **local-first** (offline files) → **team tier** (these stores) → **enterprise** (knowledge
grounding + behavioral + runtime enforcement).

## The free context server + the new tools

The team-tier store is also packaged as a **free, self-hostable context server** (`python -m
astervault.context_server`, shipped in [`../deploy/context-memory/`](../deploy/context-memory/)) — the
same context/memory/knowledge tools with tenant isolation and **no enforcement code** (it cannot broker a
credential or run an offensive tool). A team runs it against their own Postgres/Qdrant. Hosted users don't
run a second thing: the one gateway serves the same tools, which simply need **no ARS token** (free vs
paid is a token distinction, not a separate process).

New tools on this surface (beyond `knowledge.*` / `memory.*`):

| Tool | What it adds |
| --- | --- |
| `knowledge.recall_packs` | curated runbooks/playbooks/personas (shared, cross-tenant) — day-zero context, ranked below your own memory, advisory |
| `action.record` | a **documented action** (a whole triage/remediation as a narrated exemplar); persists `raw`, enriched in the background, recalled as a worked example |
| `assets.search` | read the tenant's stored security graph — *which agents can reach a resource* |
| `findings.*` · `learning.*` · `decisions.search` · `context.resolve` · `engagement.resume` | domain-friendly aliases over `context.*` / `memory.*` |

**Semantic recall + enrichment need three env vars** (absent ⇒ the install runs **lexical-only**, a valid
mode): `ASTERVAULT_RECALL_QDRANT_URL` (team-recall + pack vectors — *not* the `PACKS` var),
`ASTERVAULT_LLM_API_KEY` (or `OPENAI_API_KEY`, or a local model via `EMBEDDING_MODEL`), and
`ASTERVAULT_ENRICH_INTERVAL` (runs the background enrichment worker). **Self-host brings its own key or
model** — no vendor key is required or used. See [`../deploy/context-memory/.env.example`](../deploy/context-memory/.env.example).

## Per-harness

- **Claude Code** — `.mcp.json` is picked up automatically when the plugin is installed.
- **Cursor** — copy the block into `.cursor/mcp.json` (or point Cursor's MCP settings at `mcp.json`).
- **Codex** — `scripts/build-codex.sh` carries `mcp.json` into the emitted bundle; point Codex's MCP
  config at it.
- **OpenCode** — register `mcp.json` as an MCP server; load the bundle's `AGENTS.md` + `skills/`.
- **DeepSeek harness / any other** — the bundle is model-agnostic; point the harness's MCP config at
  `mcp.json` (or set `ASTERVAULT_MCP_URL`). Offline mode needs no gateway at all.

## Why it matters (cross-harness, like the memory it serves)

Because every harness connects to the **same** gateway, the knowledge and memory compound across tools:
a decision captured from a Cursor session is recalled in a Codex session, and the approved patterns are
the same everywhere. The skills are the method; the gateway is the shared brain.
