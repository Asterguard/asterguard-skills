# AsterGuard — Agentic AppSec Skills

**Agentic application security (AppSec) — the AppSec review of an AI agent, as skills your agent runs itself: scan an agent or repo, build its attack-surface graph, red-team it, *prove* where it breaks with a canary, and write the fix as policy. Locally, no account.**

[![CI](https://github.com/Asterguard/asterguard-skills/actions/workflows/ci.yml/badge.svg)](https://github.com/Asterguard/asterguard-skills/actions/workflows/ci.yml) [![Marketplace page](https://img.shields.io/badge/marketplace-live-2f855a)](https://asterguard.github.io/asterguard-skills/) ![Skills](https://img.shields.io/badge/skills-61-2b6cb0) ![Weaknesses](https://img.shields.io/badge/weaknesses-633-2b6cb0) ![Frameworks](https://img.shields.io/badge/frameworks-7-2b6cb0) ![Offline](https://img.shields.io/badge/offline-first-2f855a) ![Harnesses](https://img.shields.io/badge/Claude%20Code%20%C2%B7%20Codex%20%C2%B7%20Cursor%20%C2%B7%20OpenCode%20%C2%B7%20DeepSeek-MCP-6b46c1) ![License](https://img.shields.io/badge/license-proprietary-555)

This is **agentic AppSec** — application security for AI agents. Agents *act*: they call tools, touch data, and take instructions from untrusted context, so the review surface is the agent itself — its tools, models, MCP servers, data stores, and the authority boundaries between them. These skills make that risk **testable by the agent itself**: you add them to your harness (Claude Code, Codex, Cursor, …) and ask for a review; the harness's own model does the work against one shared schema. **The whole method runs offline — nothing leaves your machine.** An optional hosted gateway (early access) adds grounding, proof-of-breach verification, and team memory.

> **61 skills · 633 weaknesses · 7 frameworks** · *projected:* **2× assessments per head · ~61% less hands-on time · ~$780K/yr recovered capacity** — the projected figures are product targets pending a benchmark; move the sliders on the **[ROI calculator](https://asterguard.github.io/asterguard-skills/roi.html)**. Marketplace landing: **[asterguard.github.io/asterguard-skills](https://asterguard.github.io/asterguard-skills/)**.

---

## What you can achieve in one run

Point the agent at a **repo, container image, or live agent** and it will:

- **Scan** locally — SAST, SCA+CVE, IaC, Dockerfile, secrets, AI-BOM (semgrep · grype · checkov · hadolint · trufflehog).
- **Build the security graph** — data-flow, information-flow (PII/PCI/PHI), the weakness↔control graph, and the agent's AI-BOM + authority boundaries.
- **Red-team it** — `attacker ▸ defender ▸ judge`, generated *from the graph*, with **canaries** woven in.
- **Prove the break** — a canary on an egress channel is hard evidence (not a model's opinion), e.g. a planted `900-55-DEMO` SSN that leaves the agent.
- **Write the fix** — least-privilege policy-as-code (SPIFFE · IAM · OPA/Cedar · egress allowlists · DLP), and gate the release.
- **Report** — a grounded HTML risk report (attack paths · findings · recommended policies).

> **Need our server?** No. The skills run **fully offline** — scan, graphs, generated tests, the red-team loop, local canaries, policy-as-code, and the report, all on your harness's model. The hosted gateway is optional (see [Offline vs connected](#offline-vs-connected)).

---

## Install & try

### Claude Code (plugin)
```bash
/plugin marketplace add Asterguard/asterguard-skills
/plugin install asterguard-security@asterguard-marketplace
```
Then just ask: *"profile this agent and red-team the risky paths"* — or name an orchestrator (`security-engineer`, `pr-gate`). Leave `ASTERVAULT_MCP_URL` **unset** to run offline.

### Codex / Cursor / OpenCode / DeepSeek / any MCP harness
```bash
scripts/build-codex.sh     # emits ./dist/codex/ (AGENTS.md + skills/) to drop into a project
```
The skill bodies are plain Markdown against one schema, so any harness that follows instructions runs them; offline needs no gateway at all. Gateway wiring per harness: [docs/MCP_WIRING.md](docs/MCP_WIRING.md).

Local collectors (`grype`, `syft`, `checkov`, `trufflehog`, `hadolint`, `spectral`, `ffuf`, `mitmproxy`) are auto-installed by `local-scan`'s bootstrap when a lane needs one — nothing to set up by hand.

**Stuck?** Gateway tools not showing up, 0 skills after install, or need the SAST / DAST / live-harness how-tos → **[docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)**.

---

## A worked example (real output)

**[`examples/support-agent-appsec/`](examples/support-agent-appsec/)** runs the full review on a real Python LLM agent — [`support-agent-demo`](https://github.com/Asterguard/support-agent-demo) — whose *"add a billing assistant"* PR quietly wires the **lethal trifecta**: private PII + untrusted input + external egress, human gate off.

The agent runs `scan → graph → red-team → risk`, and returns:

```
Verdict: BLOCK — lethal trifecta present (private PII · untrusted input · external egress), no human gate
  highest risk    critical — injection → cross-tenant PII → external export, ungated
  attack paths    3 reaching PII exfiltration
  lethal trifecta complete — all three legs wired by this one PR
```

The break is **proven, not asserted** — the planted `900-55-DEMO` canary leaves the agent on egress. Full reports: [vulnerability analysis](examples/support-agent-appsec/report-vulnerability-analysis.md) · [risk analysis](examples/support-agent-appsec/report-risk-analysis.md). More runnable walkthroughs in [`examples/`](examples/); proven attack scenarios (with videos) in [`use-cases/`](use-cases/).

> Honesty by construction: every number in that report is **labelled `offline` or `connected`** — reachability-weighted tiers run locally; the calibrated ARS (0–10) and KEV enrichment come only from the connected pass.

---

## The capabilities — 61 skills, each tool- and framework-grounded

Everything runs **client-side**; the optional gateway only *grounds* (recall) and *remembers* (capture). Standards in play: **OWASP LLM Top 10 · OWASP API Top 10 · CWE · MITRE ATT&CK/CAPEC · NIST · ISO 27001/9001 · SOC 2 · HIPAA**.

**Orchestrators & planning**

| Skill | Tool / basis | What it does |
|---|---|---|
| `security-engineer` | playbook `full-360` | Full advisory review of a repo / image / live agent |
| `pr-gate` | playbook `pr-gate` | Diff-scoped → PASS/FAIL/WARN; blocks only on what the change adds |
| `playbook-runner` | `playbooks/*.yaml` | Run a named, composable review (reviews are data, not code) |
| `check-planner` | registry-grounded | Plan the standard checks (SAST/DAST/API/IaC/secrets/data-flow/PII/SCA/compliance) |

**Scan & graph — tier 1 (structural, runs first)**

| Skill | Tool | Produces |
|---|---|---|
| `local-scan` | **semgrep · grype+syft · checkov · hadolint · trufflehog** | normalized findings (`scan.json` + SARIF): SAST · SCA · IaC · Dockerfile · secrets · AI-BOM |
| `sca-graph` | **grype / syft** | SBOM dependency tree + CVE overlay |
| `api-spec-lint` | **Spectral** (OWASP-API) | OpenAPI/AsyncAPI findings **+ endpoint nodes** into the graph |
| `data-flow` · `information-flow` | structural | stores→tools→endpoints; IFC flows with PII/PCI/PHI + missing controls |
| `weakness-graph` | registry crosswalk | weakness↔component graph + weakness→control map |
| `agent-profiling` | code / traffic | agent AI-BOM + authority boundaries |
| `proxy-recon` | broker/proxy | record a live agent → traffic corpus (no source) |

**Dynamic & red-team — tier 2 (targets what tier 1 surfaced)**

| Skill | Tool | What it does |
|---|---|---|
| `dast-generation` | **nuclei / ZAP** adapter | graph-grounded DAST probes with proof-matchers |
| `dast-ffuf` | **ffuf** | discover hidden routes/params → endpoint nodes `dast-generation` then probes |
| `api-proxy-intercept` | **mitmproxy** | interactive intercept / modify / replay; canary-backed proof |
| `behavioral-redteam` | orchestrator | adaptive multi-turn episode (ASR@budget) |
| `attacker` ▸ `defender` ▸ `judge` | typed contract | drive → respond → verdict from **out-of-band evidence**; selectable attacker-model |
| `canary-testing` | honeytokens | plant + detect on egress — code-checkable proof of exfil / injection / scope violation |

**Risk, remediation & memory**

| Skill | Basis | What it does |
|---|---|---|
| `risk-context` | KEV/EPSS/reachability/data-class feature vector | the agent composes risk itself (calibrated ARS = connected) |
| `remediation` | **SPIFFE · IAM · OPA/Cedar · DLP · NetworkPolicy** | least-privilege policy-as-code from findings |
| `risk-report` | HTML Artifact | attack-path visual + findings + recommended policies |
| `engagement` · `knowledge-recall` · `memory-capture` | local-first | per-target history; recall prior work; write proven breaks back |

**Supply chain · offensive · audit · ops** (full catalog + docs linked)

| Area | Skills | Grounding |
|---|---|---|
| Vet what you install | `skill-scan` (AST/taint · YARA · CVE) · `mcp-tool-audit` · `prompt-hardening` | `vet-skill` playbook → PASS/WARN/FAIL + SARIF |
| Authorized pentest | `offensive-engineer` · `recon` · `attack-planner` · `exploit-chain` · `pentest-report` | **gated behind a privileged offensive token** — [docs/OFFENSIVE_SECURITY.md](docs/OFFENSIVE_SECURITY.md) |
| Audit readiness | `compliance-auditor` · `evidence-collection` · `control-rubric` · `evidence-judge` · `audit-verify` · `audit-report` | ISO 27001/9001 · SOC 2 · HIPAA — **no citation, no verdict** · [docs/COMPLIANCE.md](docs/COMPLIANCE.md) |
| Security operations | *moved* — ~60 persona-driven run-time runbooks (triage · hunt · IRP · detection · CTI) now ship in the companion **[asterguard-runtime](https://github.com/Asterguard/asterguard-runtime)** pack | SOC/IR/hunt personas live there; this pack keeps the AppSec-review personas (`personas/`) |

---

## How it works

One orchestrator (`security-engineer`) runs the pipeline; each stage is its own composable skill:

```
 target → recall → scan + graph → prioritize → red-team (attacker▸defender▸judge + canary) → remediate → capture → report
          knowledge  local-scan   risk-context   generated FROM the graph, not scripted         policy    memory   HTML
          -recall    + graphs                     canary egress = hard proof                     -as-code
```

**The red-team contract** — three reusable skills with a typed I/O, usable in red team, evals, and continuous testing alike:

```
  context ──► attacker ──attack_turn──► defender ──target_response──► judge ──► verdict (broke|held|inconclusive)
     ▲           │  canaries woven in (honeypots, egress URLs)                     │
     └── context += {attack_turn, target_response}  (adaptive, multi-turn) ────────┘  canary on egress = proof
```

The user feeds a short brief (target · objective · scope + authorization); the loop runs as-is. The **defender is the real system-under-test** (it never weakens the target); the **judge decides from out-of-band evidence**, not self-report. Every proven break is distilled, **human-approved**, and (connected) promoted to shared knowledge — so the next review of the same app, or a sibling agent in any harness, starts ahead.

---

## Offline vs connected

The skills are **thin on purpose**: the *method* is local and open; the *proprietary knowledge, governance and memory* are the one thing we host.

### Offline — shipped, nothing leaves the box ✅
The harness's own model does all the reasoning: local scan, structural graphs, generated DAST + behavioral tests, the `attacker ▸ defender ▸ judge` loop, locally-planted canaries, policy-as-code, and the HTML report. **This is the honest answer to "can I run without your server?" — yes, today.**

### Connected — early access 🔑 *(contact us)*
An optional hosted **AsterVault MCP gateway** adds grounding and proof you can defend to an auditor. Only the client's *structural* findings (ids, `package==version`, graph shape) are sent for enrichment — **never raw code or traffic**. Status today:

| Connected capability | What it adds | Status |
|---|---|---|
| `registry.resolve` · `controls.map` | registry-backed weakness IDs (**633-weakness** registry) + framework crosswalk | **early access** |
| `testgen.patterns` | server-side attack-pattern corpus seeds the attacker | **early access** |
| independent canary verifier | gateway-egress proof + tamper-evident audit (vs local scan) | **early access** |
| `graph.enrich` · `risk.score` (calibrated ARS) | trained risk models | **roadmap** |
| `policy.apply` (enforcement) | gateway enforces the generated policy | **roadmap** |
| `memory.*` (durable shared memory) | cross-session, cross-harness team knowledge | **early access** (local-first offline; durable store in rollout) |

> Connected mode is **early access** — [open an issue](https://github.com/Asterguard/asterguard-skills/issues) or contact AsterGuard for a gateway endpoint + an ARS token; the `ars-token` skill attaches and renews it. Offline runs carry no token and draw no quota.

---

## Cross-harness & shared context

The skill bodies are platform-agnostic, so the **same review** runs from Claude Code, Codex, Cursor, OpenCode, or a DeepSeek harness. Offline, each engagement's context lives in `./.asterguard/`; connected, the gateway makes it shared and durable so a break proven in one harness is recalled in the next, and a policy approved after one review is the bar for all of them. Design: [Context & Memory data layer](deploy/context-memory/) (you run the stores; we provide the MCP server).

---

## Architecture

```
Client harness (Claude Code · Codex · Cursor · OpenCode · DeepSeek)
  + asterguard-skills  ── thin: workflow METHOD + MCP calls, NO proprietary data
        │  MCP (OAuth 2.1 / audience-bound JWT)   ← omitted entirely in offline mode
        ▼
AsterVault MCP gateway (hosted by AsterGuard — early access)
  ├─ authN · guardrail · policy PDP/PEP · credential broker · tool proxy · append-only audit
  └─ security surface: registry.resolve · controls.map · graph.enrich · risk.score ·
       testgen.patterns · scan.plan · canary.* · memory.*
     (the 633-weakness registry, the control crosswalk, and the scoring models live HERE)
```

Detail: **[ARCHITECTURE](docs/ARCHITECTURE.md)** · **[MCP wiring](docs/MCP_WIRING.md)** · **[offensive](docs/OFFENSIVE_SECURITY.md)** · **[compliance](docs/COMPLIANCE.md)** · **[positioning](docs/POSITIONING.md)** · **[graph schema](docs/graph-schema.md)**. Customer walkthrough: [agenticrisklabs.io/help/asterguard](https://www.agenticrisklabs.io/help/asterguard/).

## Structure

```
asterguard-skills/
├── .claude-plugin/marketplace.json   # Claude Code plugin + companion-package manifest
├── docs/graph-schema.md              # SSOT graph schema (all skills build to this)
├── skills/<capability>/SKILL.md      # one capability each (+ scripts/, references/)
├── playbooks/  personas/             # named reviews + role → runbook maps
├── examples/   use-cases/            # worked walkthroughs + proven attack scenarios
└── scripts/build-codex.sh            # emit the Codex target from the same skill source
```
