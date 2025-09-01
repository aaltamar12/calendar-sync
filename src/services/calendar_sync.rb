require "google/apis/calendar_v3"
require "googleauth"

class CalendarSync
  SCOPES = [Google::Apis::CalendarV3::AUTH_CALENDAR_READONLY].freeze

  def initialize(workspace)
    @workspace = workspace
    @credentials = workspace.google_credentials
  end

  def call
    sync_to_db(fetch_events)
  end

  private

  def service
    @service ||= begin
      svc = Google::Apis::CalendarV3::CalendarService.new
      svc.authorization = Google::Auth::UserRefreshCredentials.new(
        client_id: ENV.fetch("GOOGLE_CLIENT_ID"),
        client_secret: ENV.fetch("GOOGLE_CLIENT_SECRET"),
        access_token: @credentials[:access_token],
        refresh_token: @credentials[:refresh_token]
      )
      svc
    end
  end

  def fetch_events
    result = service.list_events(
      "primary",
      single_events: true,
      order_by: "startTime",
      time_min: Time.current.iso8601,
      time_max: 30.days.from_now.iso8601,
      max_results: 100
    )
    result.items || []
  end

  def sync_to_db(events)
    events.each do |event|
      CalendarEvent.find_or_initialize_by(google_event_id: event.id, workspace: @workspace).tap do |record|
        record.assign_attributes(
          title: event.summary,
          start_at: event.start.date_time || event.start.date,
          end_at: event.end.date_time || event.end.date,
          status: event.status,
          html_link: event.html_link
        )
        record.save!
      end
    end
  end
end
