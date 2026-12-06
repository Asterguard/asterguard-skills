-- Sharing ladder columns on security_memory. Visibility stays actor / team / shared;
-- there is no separate visibility column. Existing rows default to shared so a
-- pre-ladder memory stays visible inside its tenant. New captures set the flag.

ALTER TABLE security_memory ADD COLUMN IF NOT EXISTS actor TEXT NOT NULL DEFAULT '';
ALTER TABLE security_memory ADD COLUMN IF NOT EXISTS shared BOOLEAN NOT NULL DEFAULT TRUE;

CREATE INDEX IF NOT EXISTS ix_security_memory_actor ON security_memory (tenant, actor);
