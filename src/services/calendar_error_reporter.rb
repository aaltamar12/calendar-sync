# frozen_string_literal: true

# Centralizes Sentry error reporting for calendar sync operations.
# Tags each event with workspace ID and sync type so errors can be
# filtered and alerted on in Sentry dashboards.
class CalendarErrorReporter
  def self.capture(error, workspace:, sync_type: "full", **extra)
    Sentry.with_scope do |scope|
      scope.set_tags(
        "calendar.workspace_id" => workspace.id.to_s,
        "calendar.sync_type"    => sync_type
      )
      scope.set_extras(extra)
      Sentry.capture_exception(error)
    end
  end
end
