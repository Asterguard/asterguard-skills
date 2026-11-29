-- Recall hits for pilot metrics. One row when a recall returned at least one prior item.

CREATE TABLE IF NOT EXISTS context_recall (
    id            TEXT PRIMARY KEY,
    tenant        TEXT NOT NULL,
    team          TEXT NOT NULL DEFAULT '',
    actor         TEXT NOT NULL DEFAULT '',
    engagement_id TEXT NOT NULL DEFAULT '',
    app           TEXT NOT NULL DEFAULT '',
    tool          TEXT NOT NULL,
    hits          INT NOT NULL DEFAULT 0,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS ix_context_recall_scope ON context_recall (tenant, created_at);
