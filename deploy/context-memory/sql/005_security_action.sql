-- Documented actions. The narrative is the record. Status stays raw until enrichment.

CREATE TABLE IF NOT EXISTS security_action (
    id              TEXT PRIMARY KEY,
    tenant          TEXT NOT NULL,
    team            TEXT DEFAULT '',
    app             TEXT DEFAULT '',
    actor           TEXT DEFAULT '',
    kind            TEXT NOT NULL,
    subjects        JSONB DEFAULT '[]',
    created_at      TIMESTAMPTZ DEFAULT now(),
    narrative       TEXT NOT NULL,
    document        JSONB DEFAULT '{}',
    event_seqs      BIGINT[] DEFAULT '{}',
    memory_ids      TEXT[] DEFAULT '{}',
    knowledge_delta JSONB DEFAULT '{}',
    shared          BOOLEAN DEFAULT TRUE,
    status          TEXT NOT NULL DEFAULT 'raw'
);

CREATE INDEX IF NOT EXISTS ix_security_action_scope ON security_action (tenant, app, kind);
