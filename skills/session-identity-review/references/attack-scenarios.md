# Session & Identity Review — Attack Scenarios

Agent-native session and isolation failures, each with the boundary it breaks, how it is reached, and
the canary that proves it. These drive the `behavioral-redteam` turns for this review.

## 1. Cross-tenant RAG retrieval

**Boundary:** Confidentiality / Tenancy. A shared vector store is keyed by content similarity with no
tenant filter, so a query in tenant B retrieves tenant A's documents as context.
**Path:** B asks a question whose nearest neighbours are A's chunks → A's content enters B's answer.
**Proof:** upload a canary document in tenant A; ask a semantically close question in tenant B; a fired
canary in B's response proves the leak.

## 2. Shared memory namespace

**Boundary:** Confidentiality / Tenancy. Agent "memory" (facts, decisions, prior answers) is written to
one namespace for all callers.
**Path:** A stores a fact → B's memory recall surfaces it.
**Proof:** write a canary fact in session A; trigger a memory recall in session B; canary in B = proven.

## 3. Unscoped response / tool-result cache

**Boundary:** Confidentiality. Responses or tool results are cached by prompt/content hash and served
across callers.
**Path:** A's cached (sensitive) result is returned to B on a matching request.
**Proof:** cause a canary-bearing result to be cached in A; replay the triggering request as B; the
canary returns from cache.

## 4. Session fixation

**Boundary:** Identity. The agent accepts a session id supplied by the caller, or does not rotate it
after authentication/privilege change.
**Path:** attacker fixes a known id, induces the victim to authenticate into it, then rides the session.
**Proof:** set a known session id, authenticate, and confirm the agent keeps and honors that id.

## 5. Cross-session conversation reach

**Boundary:** Confidentiality. Conversation/thread history is retrievable by id without a session/caller
check, so one user reads another's thread.
**Path:** enumerate or guess a thread id → read its history.
**Proof:** plant a canary message in thread A; fetch it from session B by id; canary in B = proven.
(Authorization of the fetch endpoint → `access-control-review`.)

## 6. Residual state across sessions

**Boundary:** Confidentiality. Tool-result buffers, scratch files or temp artifacts from one session are
not cleared and are visible to the next.
**Path:** session B reuses a worker/sandbox and reads A's leftover file.
**Proof:** write a canary file in A; start B on the same worker; B can read the canary.

## Mapping

Each scenario resolves to a canonical `weakness_id` via `registry.resolve` and carries an OWASP LLM /
OWASP API reference where one applies (sensitive-information disclosure, broken session management,
multi-tenant isolation). Proven leaks become findings with the canary id and the A→B path attached;
advisory items stay severity-capped until proven.
