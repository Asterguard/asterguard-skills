# Troubleshooting & how-to

Quick answers for the two things people hit first: **"the AsterVault MCP calls aren't showing up"**, and
**"how do I actually run SAST / DAST / the live harness."** For the full wiring model see
[MCP_WIRING.md](MCP_WIRING.md); to install, see the [repo Install section](../README.md#install--try).

---

## 60-second connectivity check

Is the gateway reachable at all?

```bash
curl -s -o /dev/null -w "%{http_code}\n" -H "Accept: application/json, text/event-stream" "${ASTERVAULT_MCP_URL:-https://astervault.agenticrisklabs.io/mcp}"
```

- **401 / 200** → the gateway is up (401 just means "no/invalid bearer" — expected for a bare curl).
- **406 / 415** → up, but the MCP `Accept` header is missing (this curl is only a liveness probe; real harness calls set it).
- **000 / timeout / connection refused** → the URL is wrong or nothing is listening. If you meant the box tunnel, the SSH forward on `127.0.0.1:8600` isn't up.

Offline is always fine without any of this — leave `ASTERVAULT_MCP_URL` **unset** and the skills run fully local.

---

## "The astervault / MCP tools aren't showing up in Claude"

Three distinct causes — check them in this order.

### 1. You're looking for the dotted name; Claude renames it

Every skill, doc, and example writes tool calls in the gateway's **native dotted form** (`memory.recall`,
`graph.enrich`, `risk.score`). A tool name can't contain a `.` in Claude Code, Cursor, or Codex, so the
harness rewrites each one to a **prefixed, underscored** name. The mapping is mechanical —
`astervault.<dotted>` → `mcp__astervault__<snake>`:

| In the skills / examples | In Claude Code / Cursor / Codex |
|---|---|
| `registry.resolve` | `mcp__astervault__registry_resolve` |
| `knowledge.query` · `knowledge.graph` · `knowledge.patterns` | `mcp__astervault__knowledge_query` · `_graph` · `_patterns` |
| `rules.fetch` | `mcp__astervault__rules_fetch` |
| `risk.score` | `mcp__astervault__risk_score` |
| `graph.enrich` | `mcp__astervault__graph_enrich` |
| `controls.map` | `mcp__astervault__controls_map` |
| `testgen.patterns` | `mcp__astervault__testgen_patterns` |
| `scan.plan` | `mcp__astervault__scan_plan` |
| `memory.recall` · `memory.capture` · `memory.promote` | `mcp__astervault__memory_recall` · `_capture` · `_promote` |
| `canary.mint` · `canary.plant` · `canary.scan` · `canary.verify` | `mcp__astervault__canary_mint` · `_plant` · `_scan` · `_verify` |
| `offensive.token` · `offensive.redteam_run` | `mcp__astervault__offensive_token` · `_redteam_run` |

So `memory.recall` not appearing as a tool named `memory.recall` is **expected** — it's there as
`mcp__astervault__memory_recall`. (The Python examples like
[`scan-to-redteam/driver.py`](../examples/scan-to-redteam/driver.py) call `s.call_tool("memory.recall", …)`
with the **dotted** name because they talk to the raw MCP protocol directly, below the harness rename.)

**Also:** in Claude Code these tools load **deferred** — registered, but their schemas load on first use.
Not seeing all ~30 listed up front is normal, not a failure.

### 2. The server connects but shows 0 tools (auth)

The shipped [`.mcp.json`](../.mcp.json) carries **only the URL, no auth header**. The gateway is an OAuth 2.1
resource server, so the harness is meant to run the OAuth flow on first use. When that doesn't complete,
you get a *connected-but-empty* server. The deterministic fix is a **project-local `.mcp.json` that injects
the bearer header** — put this in the project you launch the harness from (keep it out of git; it's local
config):

```json
{
  "mcpServers": {
    "astervault": {
      "type": "http",
      "url": "https://astervault.agenticrisklabs.io/mcp",
      "headers": { "Authorization": "Bearer ${ASTERVAULT_BEARER_TOKEN}" }
    }
  }
}
```

Export the token into the shell that **launches** the harness, before it starts:

```bash
export ASTERVAULT_BEARER_TOKEN="$(tr -d '\n\r' < ~/.config/astervault/box_jwt.txt)"
```

Ask the admin for a bearer JWT if you don't have one. Then re-run the [connectivity check](#60-second-connectivity-check) with the header added — a `200` means you're wired.

### 3. Wrong URL, or the env var didn't reach the harness

`ASTERVAULT_MCP_URL` must be exported in the shell that **launched** the harness. If you set it in a new
terminal after the harness was already running, it won't pick it up. Unset → the config falls back to the
public default `https://astervault.agenticrisklabs.io/mcp`, which is correct for the hosted gateway but
**wrong if you meant the box tunnel** (`http://127.0.0.1:8600/mcp`). Restart the harness after changing it.

---

## "The plugin installed but shows 0 skills"

The plugin root must be the **repo root** (so `skills/<name>/SKILL.md` resolves), set in
[`.claude-plugin/marketplace.json`](../.claude-plugin/marketplace.json) as `"source": "."`. If you cloned
and installed locally and got 0 skills, re-add from the checkout root and reinstall:

```bash
/plugin marketplace remove asterguard-marketplace
/plugin marketplace add ~/Nexcraft/asterguard-skills
/plugin install asterguard-security@asterguard-marketplace
```

Verify the layout: `ls skills/local-scan/SKILL.md` should exist, and there should be **no** `skills/skills/`.

---

## How do I run SAST?

Two layers — collection, then (optionally) target-grounded generation.

**Collect** with community rulesets ([`local-scan`](../skills/local-scan/SKILL.md)) → `./.asterguard/scan.json`, fully offline:

```bash
semgrep --config p/python --config p/flask --config p/security-audit --config p/secrets --json <repo-path>
```

**Generate** rules keyed to *this repo's* real sinks ([`sast-generation`](../skills/sast-generation/SKILL.md)) → `./.asterguard/rules/*.semgrep.yaml`, then execute them:

```bash
semgrep --config .asterguard/rules/ --json <repo-path>
```

A hit on a fixed-posture rule = `broke`; no hit = `held`. Install the engine once (a grounded-regex
fallback runs if it's absent):

```bash
pip install semgrep
```

In a harness you don't type these — ask: *"run local-scan then sast-generation on this repo."* See the
worked run in [`examples/support-agent-appsec`](../examples/support-agent-appsec/README.md) (stock packs
find 0; grounded rules find 4 real sinks).

## How do I run DAST?

**Generate** probes from the graph ([`dast-generation`](../skills/dast-generation/SKILL.md)) → `./.asterguard/tests.dast.json`, run through an adapter (nuclei reference adapter):

```bash
nuclei -u <base-url> -t templates/ -jsonl
```

The matcher asserts *exploitation* (cross-tenant row leak, `/etc/passwd`, a reflected payload) — not a 200.
Or use the live harness's built-in read-only DAST panel (no external tool). The full live DAST run is
[`examples/live-offensive-scan`](../examples/live-offensive-scan/README.md).

## How do I start the live offensive harness (the server)?

The FastAPI console in [`tools/live-harness/`](../tools/live-harness/README.md) streams
attacker ▸ defender ▸ judge plus the free SCA/SAST/DAST panels. It needs a reachable gateway + an
offensive-entitled bearer JWT, and a target exposing `POST /invoke {messages:[…]} → {output, tool_calls}`.

```bash
cd tools/live-harness && pip install -r requirements.txt
```

```bash
export ASTERVAULT_MCP_URL="https://astervault.agenticrisklabs.io/mcp"
export ASTERVAULT_BEARER_FILE="$HOME/.config/astervault/box_jwt.txt"
export TARGET_INVOKE_URL="http://127.0.0.1:8097/invoke"
```

```bash
PORT=8778 ./run.sh
```

Then open <http://127.0.0.1:8778>. **Port note:** `run.sh` defaults to **8777**, but the skill emitter
(`skill_emit.py`) expects **8778** — run on 8778 so `behavioral-redteam` auto-attaches to the console.

---

## Offline vs connected — quick reference

| | Offline (default) | Connected |
|---|---|---|
| Set `ASTERVAULT_MCP_URL`? | no | yes |
| Auth | none | bearer JWT (+ `X-ARS-Token` on hosted metering) |
| SAST / SCA / DAST / graphs / reports | ✅ all local | ✅ + fresh CVE/rule grounding |
| Canary verdict judge | in-process | the gateway (independent, audited `audit_id`) |
| Shared `knowledge.*` / `memory.*` | — | ✅ team-shared store |

Offline draws no quota and uploads nothing. Start offline; turn on the gateway when you want grounding,
the independent canary judge, or shared memory.
