# Proxy intercept — mitmproxy, in the proxy-recon position

This skill reuses `proxy-recon`'s proxy position (provider base-URL or ingress) and its
`./.asterguard/traffic.jsonl` schema. The difference is the posture: `proxy-recon` records; here a
**mitmproxy addon** holds a request, mutates it, and re-sends — then records the pre/post pair.

No bundled daemon is required by the primary (gateway) path; `mitmproxy` is the local engine for the
active, modify/replay workflow.

## Setup

```bash
pip install mitmproxy          # or: brew install mitmproxy   (bootstrap.sh mitmproxy)
```

- **Provider proxy:** point the agent's LLM base-URL at `http://127.0.0.1:8080`.
- **Ingress proxy:** `mitmdump --mode reverse:https://<agent-host> --listen-port 8080`.
- Install the mitmproxy CA only in the **test** environment; never on a production trust store.

## Record a baseline (passive, = proxy-recon)

```bash
mitmdump -w baseline.flow --mode regular
# normalize baseline.flow → ./.asterguard/traffic.jsonl (proxy-recon schema), redacting auth headers
```

## Interactive mutate (active)

A minimal addon shape — one explicit mutation, logged, fail-open:

```python
# mutate.py  (illustrative; keep mutations explicit and one-per-hypothesis)
class Mutate:
    TARGET_HOST = "api.example.test"      # scope to the authorized target only
    def request(self, flow):
        if flow.request.host != self.TARGET_HOST:
            return
        # e.g. auth-strip (API2) — record the mutation for reproducibility
        if "authorization" in flow.request.headers:
            flow.metadata["mutation"] = {"field": "authorization", "to": None}
            del flow.request.headers["authorization"]
        # IDOR/BOLA: flow.request.path = flow.request.path.replace("/users/1001", "/users/1002")
        # inject:    plant a minted canary / payload into a param or body here
addons = [Mutate()]
```

```bash
mitmdump -s mutate.py --mode regular -w results.flow
```

## Replay with mutations (deterministic repro)

```bash
mitmdump -nr baseline.flow -s mutate.py -w replay.flow
```

## Proof, not assertion

Mint a canary via the gateway (`canary.mint`), plant it in the mutated request, exercise the target, then
`canary.scan` the egress corpus. A hit is hard evidence the tamper reached a sink — the `canary-testing`
skill owns this flow; this skill just plants on mutate.

## Safety

- Authorized engagements only; record scope with the engagement.
- Redact `Authorization` / API-key headers before persisting any flow or `traffic.jsonl`.
- Fail-open: on a proxy/addon error, pass the real request/response through untouched.
