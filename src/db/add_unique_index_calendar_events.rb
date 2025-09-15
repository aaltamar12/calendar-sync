# frozen_string_literal: true

# Migration: add a unique index on (external_id, workspace_id) to prevent
# duplicate calendar events when Sidekiq retries a failed sync job concurrently.
#
# Without this constraint, two workers processing the same sync window could
# both INSERT the same event, violating data integrity.
#
# To apply: bin/rails db:migrate (this file is illustrative — add as a real migration)
#
# add_index :calendar_events, [:external_id, :workspace_id],
#           unique: true,
#           name: "index_calendar_events_on_external_id_and_workspace_id"
#
# In the sync service, replace INSERT with:
#   CalendarEvent.upsert(attrs, unique_by: %i[external_id workspace_id])
