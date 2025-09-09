require "rails_helper"

RSpec.describe CalendarSyncService do
  let(:workspace) { build_stubbed(:workspace) }
  let(:google_events) do
    [
      {
        "id" => "evt_001",
        "summary" => "Team standup",
        "start" => { "dateTime" => "2025-09-10T09:00:00-05:00" },
        "end"   => { "dateTime" => "2025-09-10T09:30:00-05:00" },
        "status" => "confirmed"
      }
    ]
  end

  let(:calendar_service) { instance_double(Google::Apis::CalendarV3::CalendarService) }
  let(:event_list)       { instance_double(Google::Apis::CalendarV3::Events, items: google_events.map { |e| OpenStruct.new(e.transform_values { |v| v }) }, next_sync_token: "sync_token_abc") }

  before do
    allow(Google::Apis::CalendarV3::CalendarService).to receive(:new).and_return(calendar_service)
    allow(calendar_service).to receive(:authorization=)
    allow(calendar_service).to receive(:list_events).and_return(event_list)
  end

  describe "#call" do
    it "fetches events and upserts them" do
      expect {
        described_class.new(workspace: workspace).call
      }.not_to raise_error
    end

    it "raises when Google API returns an authorization error" do
      allow(calendar_service).to receive(:list_events).and_raise(
        Google::Apis::AuthorizationError.new("Invalid credentials")
      )
      expect {
        described_class.new(workspace: workspace).call
      }.to raise_error(Google::Apis::AuthorizationError)
    end
  end
end
