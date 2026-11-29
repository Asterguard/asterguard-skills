-- Curated packs. Cross-tenant and read-only on the context server.
-- The seeder is the writer. Each row carries source, source_ref, license, and attribution.
-- Vectors live in the security_pack_item Qdrant collection, separate from team recall
-- and from the prod SSOT catalog, which is not created here.

CREATE TABLE IF NOT EXISTS security_pack_item (
    id           TEXT PRIMARY KEY,
    pack_id      TEXT NOT NULL,
    source       TEXT NOT NULL,
    source_ref   TEXT NOT NULL DEFAULT '',
    license      TEXT NOT NULL,
    content_type TEXT NOT NULL DEFAULT 'operational',
    kind         TEXT NOT NULL,
    family       TEXT DEFAULT '',
    role         TEXT DEFAULT '',
    tool         TEXT DEFAULT '',
    frameworks   TEXT[] DEFAULT '{}',
    subjects     JSONB DEFAULT '[]',
    narrative    TEXT NOT NULL,
    document     JSONB DEFAULT '{}',
    version      TEXT DEFAULT '',
    shared_scope TEXT NOT NULL DEFAULT 'all'
);

CREATE INDEX IF NOT EXISTS ix_security_pack_item_scope ON security_pack_item (shared_scope, pack_id, kind);
