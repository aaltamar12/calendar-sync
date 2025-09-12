# frozen_string_literal: true

# Handles incremental Google Calendar sync using the syncToken returned by
# each full sync. Only changed/deleted events are fetched on subsequent runs,
# reducing API quota consumption significantly for large calendars.
class IncrementalSync
  FULL_SYNC_TRIGGER_ERRORS = [
    Google::Apis::ClientError,   # 410 Gone — sync token expired
    Google::Apis::RateLimitError
  ].freeze

  def initialize(workspace:, calendar_id: "primary")
    @workspace = workspace
    @calendar_id = calendar_id
  end

  def call
    sync_token = load_sync_token
    events, new_token = fetch_events(sync_token: sync_token)
    upsert_events(events)
    store_sync_token(new_token)
  rescue *FULL_SYNC_TRIGGER_ERRORS => e
    Rails.logger.warn("[IncrementalSync] Falling back to full sync: #{e.message}")
    clear_sync_token
    events, new_token = fetch_events(sync_token: nil)
    upsert_events(events)
    store_sync_token(new_token)
  end

  private

  def fetch_events(sync_token: nil)
    service = build_calendar_service
    params  = { calendar_id: @calendar_id, max_results: 250 }
    params[:sync_token] = sync_token if sync_token

    result = service.list_events(@calendar_id, **params)
    [result.items, result.next_sync_token]
  end

  def upsert_events(events)
    events.each do |event|
      CalendarEvent.upsert(
        { external_id: event.id, workspace_id: @workspace.id,
          summary: event.summary, status: event.status,
          starts_at: event.start&.date_time || event.start&.date,
          ends_at:   event.end&.date_time   || event.end&.date },
        unique_by: %i[external_id workspace_id]
      )
    end
  end

  def build_calendar_service
    service = Google::Apis::CalendarV3::CalendarService.new
    service.authorization = Signet::OAuth2::Client.new(
      access_token: @workspace.google_access_token
    )
    service
  end

  def sync_token_key = "calendar_sync_token:#{@workspace.id}:#{@calendar_id}"

  def load_sync_token   = Redis.current.get(sync_token_key)
  def store_sync_token(t) = Redis.current.set(sync_token_key, t)
  def clear_sync_token    = Redis.current.del(sync_token_key)
end
