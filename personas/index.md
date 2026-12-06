---
type: Persona
title: "AppSec Review Personas"
description: "Index of the AppSec-review personas for this pack — the security engineer, red team, governance, and evaluation roles that drive the review playbooks. The SOC / incident-response / threat-hunting personas live in the companion asterguard-runtime pack."
---
# AppSec Review Personas

These are the roles that drive the **AppSec review** side of AsterGuard — *inventory → attack surface → review → test → findings/risk → compliance → offensive* against an AI agent or app before (and around) release. Each persona works through the **engagement + the security graph + the AsterVault gateway**. The run-time **SOC, incident-response, threat-hunting, detection-engineering and CTI** personas (and the ~60 operational runbooks they drive) live in the companion **[asterguard-runtime](https://github.com/Asterguard/asterguard-runtime)** pack.

## Organization by Function

### Security Engineering
Building, scanning and remediating the agent-security capability:
- **[Agent Security Engineer](./security_engineer.md)** — gateway wiring, graph build, scan, policy-as-code enforcement and remediation.

### Testing
- **[Agent Red Team](./red_team.md)** — authorized offensive testing (`behavioral-redteam`), dual-use discipline.

### Evaluation
- **[LLM Judge](./llm_judge.md)** — grades review executions and test verdicts (trajectory / schema / rubric / benchmark).

### Leadership and Governance
Strategy, risk, and compliance over the agent estate:
- **[CISO](./ciso.md)** — agent-security strategy, ARS/DRS risk posture, oversight.
- **[Compliance Manager](./compliance_manager.md)** — weakness→control coverage, audit evidence, posture.

```{toctree}
:maxdepth: 1
:caption: All Personas:

personas
security_engineer
red_team
llm_judge
ciso
compliance_manager
```
