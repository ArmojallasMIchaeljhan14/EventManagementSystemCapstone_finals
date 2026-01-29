# Supabase Migrations

This directory contains database migrations for the Event Management System.

## Migration Files

Migrations are numbered and run in order:

1. `20250129000000_initial_schema.sql` - Core tables (users, events, event_requests, venues)
2. `20250129000001_registration_system.sql` - Event registrations and favorites
3. `20250129000002_program_flow.sql` - Program flows and activities
4. `20250129000003_multimedia_system.sql` - Multimedia posts, comments, likes
5. `20250129000004_reports_system.sql` - Reports and communication
6. `20250129000005_calendar_and_otp.sql` - Calendar events and OTP table
7. `20250129000006_storage_bucket.sql` - Storage bucket setup

## How to Apply Migrations

### Option 1: Using Supabase CLI (Recommended)

```bash
# Link to your Supabase project
supabase link --project-ref your-project-ref

# Push migrations
supabase db push
```

### Option 2: Manual Execution

1. Go to Supabase Dashboard → SQL Editor
2. Run each migration file in order (00000, 00001, 00002, etc.)
3. Verify each migration completes successfully

### Option 3: Single Combined File (Optional)

If you prefer to run all migrations at once manually, you can combine them:

```bash
cat supabase/migrations/20250129*.sql > combined_migration.sql
```

Then run `combined_migration.sql` in Supabase SQL Editor. Note: This file is not tracked in git and can be regenerated anytime.

## Important Notes

- Migrations use `CREATE TABLE IF NOT EXISTS` and `ALTER TABLE ... ADD COLUMN IF NOT EXISTS` for safety
- RLS policies are created with `DROP POLICY IF EXISTS` to avoid conflicts
- All migrations are idempotent (safe to run multiple times)
- Foreign keys reference `auth.users(id)` for user relationships

## Database Structure

### Core Tables
- `users` (extends auth.users)
- `events`
- `event_requests`
- `venues`
- `venue_bookings`

### Registration System
- `event_registrations`
- `event_favorites`

### Additional Features
- `program_flows` & `program_flow_activities`
- `multimedia_posts`, `multimedia_comments`, `multimedia_likes`
- `reports` & `report_messages`
- `calendar_events`
- `otps`

### Storage
- `venue-images` bucket for venue images
