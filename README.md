# calendar-sync

Google Calendar sync service — OAuth2 token management, event fetch and upsert, Sidekiq background job.

## Setup

```bash
bundle install
cp .env.example .env
rails db:setup
```

## Environment Variables

| Variable | Description |
|---|---|
| `GOOGLE_CLIENT_ID` | OAuth2 client ID |
| `GOOGLE_CLIENT_SECRET` | OAuth2 client secret |
| `GOOGLE_REDIRECT_URI` | OAuth2 callback URL |
| `REDIS_URL` | Redis for Sidekiq and token cache |
| `DATABASE_URL` | PostgreSQL connection string |

## Usage

```ruby
# Trigger a sync for a workspace
CalendarSyncJob.perform_async(workspace_id: workspace.id)

# Or directly
CalendarSyncService.new(workspace: workspace).call
```
