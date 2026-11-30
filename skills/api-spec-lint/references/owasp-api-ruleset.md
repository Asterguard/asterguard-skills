# OWASP-API Spectral ruleset + rule → weakness map

The seed ruleset `api-spec-lint` runs. It extends Spectral's built-in `spectral:oas` (and
`spectral:asyncapi` for AsyncAPI docs) and adds OWASP API Top 10 (2023) security rules. Copy the block
below to `.spectral.yaml`, or keep a `warn`-only variant for phased rollout and this `error` variant for
the CI gate (`spectral lint <spec> --ruleset .spectral.yaml -f json --fail-severity error`).

```yaml
# .spectral.yaml — AsterGuard OWASP-API security ruleset (seed; tune per org)
extends: ["spectral:oas"]
rules:
  # API1/API5 — missing object/function authorization: every operation must declare security
  operation-security-defined:
    description: "API1/API5 — operation has no security defined"
    severity: error
    given: "$.paths[*][get,post,put,patch,delete]"
    then: { field: security, function: truthy }
  # API2 — broken authentication: a security scheme must exist
  security-schemes-defined:
    description: "API2 — no security scheme defined on the document"
    severity: error
    given: "$.components.securitySchemes"
    then: { function: truthy }
  # API2 — no HTTP Basic auth
  no-http-basic:
    description: "API2 — HTTP Basic auth is not allowed"
    severity: error
    given: "$.components.securitySchemes[*]"
    then: { field: scheme, function: pattern, functionOptions: { notMatch: "^basic$" } }
  # API8 — security misconfiguration: servers must be HTTPS
  servers-use-https:
    description: "API8 — server URL must use https"
    severity: error
    given: "$.servers[*].url"
    then: { function: pattern, functionOptions: { match: "^https://" } }
  # API3 — excessive data exposure: PII-named query/path params are a design smell
  no-pii-named-params:
    description: "API3 — parameter name looks like a sensitive field"
    severity: warn
    given: "$.paths[*][*].parameters[?(@.in=='query' || @.in=='path')].name"
    then: { function: pattern, functionOptions: { notMatch: "/(ssn|social.?security|credit.?card|card.?number|password|passwd|secret|api.?key|token)/i" } }
  # API4 — unrestricted resource consumption: responses should declare rate-limit headers
  rate-limit-headers:
    description: "API4 — response should expose rate-limit headers"
    severity: warn
    given: "$.paths[*][*].responses[*].headers"
    then: { function: defined }
  # API9 — improper inventory: version must be present
  api-version-required:
    description: "API9 — info.version is required"
    severity: error
    given: "$.info"
    then: { field: version, function: truthy }
```

## Rule → `weakness_id` map (resolve via `registry.resolve`; this is the offline fallback)

| Spectral rule | OWASP API (2023) | CWE (approx) | `weakness_id` (canonical) |
|---|---|---|---|
| `operation-security-defined` | API1 / API5 (BOLA / BFLA) | CWE-862 | `missing_authorization` |
| `security-schemes-defined` | API2 | CWE-306 | `missing_authentication` |
| `no-http-basic` | API2 | CWE-522 | `weak_authentication` |
| `servers-use-https` | API8 | CWE-319 | `cleartext_transmission` |
| `no-pii-named-params` | API3 | CWE-213 | `excessive_data_exposure` |
| `rate-limit-headers` | API4 | CWE-770 | `missing_rate_limit` |
| `api-version-required` | API9 | CWE-1059 | `improper_inventory` |

> The `weakness_id` values are the **expected** canonical ids; `registry.resolve` is the source of truth.
> If a mapping has no match in the loaded registry, emit the finding with the rule id + CWE and let
> `weakness-graph` resolve it — never fabricate a `weakness_id`.

## AsyncAPI / Arazzo

For AsyncAPI docs, swap `extends` to `["spectral:asyncapi"]` (channel/operation security instead of
HTTP methods); for Arazzo workflows use `["spectral:arazzo"]`. The endpoint-node emission uses the
channel/operation address as the `path` and the AsyncAPI `security` as `auth`.
