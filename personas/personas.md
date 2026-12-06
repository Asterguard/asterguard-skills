---
type: Persona
title: "Agent-Security Personas"
description: "Overview of the agent-security-ops personas in this directory — their responsibilities, skills, AsterVault gateway tooling, and the runbook skills each drives — grouped by function."
related:
  - security_engineer
  - red_team
  - ciso
  - compliance_manager
  - llm_judge
---
# Agent-Security Personas

This directory describes the **AppSec-review** roles for this pack — each persona's responsibilities, skills, the **AsterVault gateway** surface it uses (`registry.*`, `graph.enrich`, `risk.score`, `controls.map`, `knowledge.*`, `memory.*`, `canary.*`, `policy.apply`), and the review skills it owns or consumes. The "case" is always the long-lived **engagement**; findings/decisions flow to shared memory; connected calls are metered (`X-ARS-Token`) and return an `audit_id`. The run-time SOC / IR / threat-hunting / detection-engineering / CTI personas live in the companion **[asterguard-runtime](https://github.com/Asterguard/asterguard-runtime)** pack.

## Security Engineering
*   [Agent Security Engineer](./security_engineer.md) — gateway wiring, graph build, scan, policy-as-code enforcement and remediation.

## Testing
*   [Agent Red Team](./red_team.md) — authorized offensive testing via `behavioral-redteam` (attacker/defender/judge), under dual-use discipline.

## Evaluation
*   [LLM Judge](./llm_judge.md) — grades review executions and test verdicts via `security-judge`.

## Leadership and Governance
*   [CISO](./ciso.md) — agent-security strategy, ARS/DRS risk posture, oversight.
*   [Compliance Manager](./compliance_manager.md) — weakness→control coverage, audit evidence, compliance posture.
