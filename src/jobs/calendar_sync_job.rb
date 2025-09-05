class CalendarSyncJob
  include Sidekiq::Job

  sidekiq_options queue: :default, retry: 3, lock: :until_executed, on_conflict: :reject

  def perform(workspace_id)
    workspace = Workspace.find(workspace_id)
    return unless workspace.google_calendar_connected?
    CalendarSync.new(workspace).call
    workspace.update!(calendar_synced_at: Time.current)
  rescue Google::Apis::AuthorizationError => e
    Rails.logger.error "[CalendarSync] Auth error for workspace #{workspace_id}: #{e.message}"
    workspace&.update!(google_calendar_disconnected: true)
  end
end
