-- Defence-in-depth under the gateway filter. The server sets these on each transaction:
--   SELECT set_config('app.tenant', '<tenant>', true);
--   SELECT set_config('app.actor',  '<sub>', true);
--   SELECT set_config('app.teams',  '<team,team>', true);
-- The table owner and superuser bypass RLS unless FORCE is set. FORCE is intentionally
-- off: enrichment and other unscoped maintenance run as the owner. A non-owner role
-- is the one these policies constrain.
-- Requires 007_memory_ladder.sql (security_memory.actor / security_memory.shared).

ALTER TABLE security_memory     ENABLE ROW LEVEL SECURITY;
ALTER TABLE engagement_context  ENABLE ROW LEVEL SECURITY;
ALTER TABLE engagement_event    ENABLE ROW LEVEL SECURITY;
ALTER TABLE working_memory      ENABLE ROW LEVEL SECURITY;
ALTER TABLE security_action     ENABLE ROW LEVEL SECURITY;

CREATE POLICY memory_ladder ON security_memory
    USING (
        tenant = current_setting('app.tenant', true)
        AND (
            actor = current_setting('app.actor', true)
            OR (
                shared
                AND (
                    team = ''
                    OR team = ANY (string_to_array(coalesce(current_setting('app.teams', true), ''), ','))
                )
            )
        )
    );

CREATE POLICY context_team ON engagement_context
    USING (
        tenant = current_setting('app.tenant', true)
        AND (
            team = ''
            OR team = ANY (string_to_array(coalesce(current_setting('app.teams', true), ''), ','))
        )
    );

CREATE POLICY event_tenant ON engagement_event
    USING (tenant = current_setting('app.tenant', true));

CREATE POLICY scratch_tenant ON working_memory
    USING (tenant = current_setting('app.tenant', true));

CREATE POLICY action_ladder ON security_action
    USING (
        tenant = current_setting('app.tenant', true)
        AND (
            actor = current_setting('app.actor', true)
            OR (
                shared
                AND (
                    coalesce(team, '') = ''
                    OR team = ANY (string_to_array(coalesce(current_setting('app.teams', true), ''), ','))
                )
            )
        )
    );
