-- ===================================================================
-- CONVERT USERS TABLE AND ALL FOREIGN KEYS TO UUID
-- Migration: 20250129000014_convert_to_uuid.sql
-- ===================================================================
-- This migration converts users.id from integer to UUID and updates
-- all foreign key references across all tables

-- Step 1: Create a mapping table to store integer -> UUID mappings
CREATE TABLE IF NOT EXISTS _user_id_mapping (
  old_id INTEGER PRIMARY KEY,
  new_id UUID NOT NULL UNIQUE
);

-- Step 2: Generate UUIDs for all existing users
INSERT INTO _user_id_mapping (old_id, new_id)
SELECT id, gen_random_uuid()
FROM public.users
ON CONFLICT (old_id) DO NOTHING;

-- Step 3: Add new UUID column to users table
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS id_uuid UUID;

-- Step 4: Populate UUID column with mapped values
UPDATE public.users u
SET id_uuid = m.new_id
FROM _user_id_mapping m
WHERE u.id = m.old_id;

-- Step 5: Drop all foreign key constraints that reference users.id
ALTER TABLE event_requests DROP CONSTRAINT IF EXISTS event_requests_requester_id_fkey;
ALTER TABLE event_requests DROP CONSTRAINT IF EXISTS event_requests_reviewed_by_fkey;
ALTER TABLE event_registrations DROP CONSTRAINT IF EXISTS event_registrations_participant_id_fkey;
ALTER TABLE event_favorites DROP CONSTRAINT IF EXISTS event_favorites_user_id_fkey;
ALTER TABLE notifications DROP CONSTRAINT IF EXISTS notifications_user_id_fkey;
ALTER TABLE reports DROP CONSTRAINT IF EXISTS reports_reporter_id_fkey;
ALTER TABLE report_messages DROP CONSTRAINT IF EXISTS report_messages_sender_id_fkey;
ALTER TABLE program_flows DROP CONSTRAINT IF EXISTS program_flows_organizer_id_fkey;
ALTER TABLE multimedia_posts DROP CONSTRAINT IF EXISTS multimedia_posts_user_id_fkey;
ALTER TABLE multimedia_comments DROP CONSTRAINT IF EXISTS multimedia_comments_user_id_fkey;
ALTER TABLE multimedia_likes DROP CONSTRAINT IF EXISTS multimedia_likes_user_id_fkey;
ALTER TABLE venue_bookings DROP CONSTRAINT IF EXISTS venue_bookings_booked_by_fkey;
ALTER TABLE events DROP CONSTRAINT IF EXISTS events_organizer_id_fkey;

-- Step 6: Drop ALL RLS policies temporarily (they depend on columns we're converting)
-- Drop policies on all tables that reference user IDs
DO $$
DECLARE
  r RECORD;
  tables TEXT[] := ARRAY[
    'event_requests', 'event_registrations', 'event_favorites', 'notifications',
    'reports', 'report_messages', 'multimedia_posts', 'multimedia_comments',
    'multimedia_likes', 'program_flows', 'program_flow_activities', 'venue_bookings',
    'events', 'calendar_events'
  ];
  table_name TEXT;
BEGIN
  FOREACH table_name IN ARRAY tables LOOP
    IF EXISTS (SELECT 1 FROM pg_tables WHERE schemaname = 'public' AND tablename = table_name) THEN
      FOR r IN (
        SELECT policyname 
        FROM pg_policies 
        WHERE schemaname = 'public' AND tablename = table_name
      ) LOOP
        EXECUTE format('DROP POLICY IF EXISTS %I ON %I', r.policyname, table_name);
      END LOOP;
    END IF;
  END LOOP;
END $$;

-- Step 7: Convert all foreign key columns to UUID and update values
DO $$
DECLARE
  rec RECORD;
BEGIN
  -- Convert event_requests.requester_id
  ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS requester_id_uuid UUID;
  UPDATE event_requests er
  SET requester_id_uuid = m.new_id
  FROM _user_id_mapping m
  WHERE er.requester_id::text = m.old_id::text;
  ALTER TABLE event_requests DROP COLUMN IF EXISTS requester_id;
  ALTER TABLE event_requests RENAME COLUMN requester_id_uuid TO requester_id;
  ALTER TABLE event_requests ALTER COLUMN requester_id SET NOT NULL;

  -- Convert event_requests.reviewed_by
  ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS reviewed_by_uuid UUID;
  UPDATE event_requests er
  SET reviewed_by_uuid = m.new_id
  FROM _user_id_mapping m
  WHERE er.reviewed_by::text = m.old_id::text;
  ALTER TABLE event_requests DROP COLUMN IF EXISTS reviewed_by;
  ALTER TABLE event_requests RENAME COLUMN reviewed_by_uuid TO reviewed_by;

  -- Convert event_registrations.participant_id
  ALTER TABLE event_registrations ADD COLUMN IF NOT EXISTS participant_id_uuid UUID;
  UPDATE event_registrations er
  SET participant_id_uuid = m.new_id
  FROM _user_id_mapping m
  WHERE er.participant_id::text = m.old_id::text;
  ALTER TABLE event_registrations DROP COLUMN IF EXISTS participant_id;
  ALTER TABLE event_registrations RENAME COLUMN participant_id_uuid TO participant_id;
  ALTER TABLE event_registrations ALTER COLUMN participant_id SET NOT NULL;

  -- Convert event_favorites.user_id
  ALTER TABLE event_favorites ADD COLUMN IF NOT EXISTS user_id_uuid UUID;
  UPDATE event_favorites ef
  SET user_id_uuid = m.new_id
  FROM _user_id_mapping m
  WHERE ef.user_id::text = m.old_id::text;
  ALTER TABLE event_favorites DROP COLUMN IF EXISTS user_id;
  ALTER TABLE event_favorites RENAME COLUMN user_id_uuid TO user_id;
  ALTER TABLE event_favorites ALTER COLUMN user_id SET NOT NULL;

  -- Convert notifications.user_id
  ALTER TABLE notifications ADD COLUMN IF NOT EXISTS user_id_uuid UUID;
  UPDATE notifications n
  SET user_id_uuid = m.new_id
  FROM _user_id_mapping m
  WHERE n.user_id::text = m.old_id::text;
  ALTER TABLE notifications DROP COLUMN IF EXISTS user_id;
  ALTER TABLE notifications RENAME COLUMN user_id_uuid TO user_id;
  ALTER TABLE notifications ALTER COLUMN user_id SET NOT NULL;

  -- Convert reports.reporter_id
  ALTER TABLE reports ADD COLUMN IF NOT EXISTS reporter_id_uuid UUID;
  UPDATE reports r
  SET reporter_id_uuid = m.new_id
  FROM _user_id_mapping m
  WHERE r.reporter_id::text = m.old_id::text;
  ALTER TABLE reports DROP COLUMN IF EXISTS reporter_id;
  ALTER TABLE reports RENAME COLUMN reporter_id_uuid TO reporter_id;
  ALTER TABLE reports ALTER COLUMN reporter_id SET NOT NULL;

  -- Convert report_messages.sender_id
  ALTER TABLE report_messages ADD COLUMN IF NOT EXISTS sender_id_uuid UUID;
  UPDATE report_messages rm
  SET sender_id_uuid = m.new_id
  FROM _user_id_mapping m
  WHERE rm.sender_id::text = m.old_id::text;
  ALTER TABLE report_messages DROP COLUMN IF EXISTS sender_id;
  ALTER TABLE report_messages RENAME COLUMN sender_id_uuid TO sender_id;
  ALTER TABLE report_messages ALTER COLUMN sender_id SET NOT NULL;

  -- Convert program_flows.organizer_id
  ALTER TABLE program_flows ADD COLUMN IF NOT EXISTS organizer_id_uuid UUID;
  UPDATE program_flows pf
  SET organizer_id_uuid = m.new_id
  FROM _user_id_mapping m
  WHERE pf.organizer_id::text = m.old_id::text;
  ALTER TABLE program_flows DROP COLUMN IF EXISTS organizer_id;
  ALTER TABLE program_flows RENAME COLUMN organizer_id_uuid TO organizer_id;
  ALTER TABLE program_flows ALTER COLUMN organizer_id SET NOT NULL;

  -- Convert multimedia_posts.user_id
  ALTER TABLE multimedia_posts ADD COLUMN IF NOT EXISTS user_id_uuid UUID;
  UPDATE multimedia_posts mp
  SET user_id_uuid = m.new_id
  FROM _user_id_mapping m
  WHERE mp.user_id::text = m.old_id::text;
  ALTER TABLE multimedia_posts DROP COLUMN IF EXISTS user_id;
  ALTER TABLE multimedia_posts RENAME COLUMN user_id_uuid TO user_id;
  ALTER TABLE multimedia_posts ALTER COLUMN user_id SET NOT NULL;

  -- Convert multimedia_comments.user_id
  ALTER TABLE multimedia_comments ADD COLUMN IF NOT EXISTS user_id_uuid UUID;
  UPDATE multimedia_comments mc
  SET user_id_uuid = m.new_id
  FROM _user_id_mapping m
  WHERE mc.user_id::text = m.old_id::text;
  ALTER TABLE multimedia_comments DROP COLUMN IF EXISTS user_id;
  ALTER TABLE multimedia_comments RENAME COLUMN user_id_uuid TO user_id;
  ALTER TABLE multimedia_comments ALTER COLUMN user_id SET NOT NULL;

  -- Convert multimedia_likes.user_id
  ALTER TABLE multimedia_likes ADD COLUMN IF NOT EXISTS user_id_uuid UUID;
  UPDATE multimedia_likes ml
  SET user_id_uuid = m.new_id
  FROM _user_id_mapping m
  WHERE ml.user_id::text = m.old_id::text;
  ALTER TABLE multimedia_likes DROP COLUMN IF EXISTS user_id;
  ALTER TABLE multimedia_likes RENAME COLUMN user_id_uuid TO user_id;
  ALTER TABLE multimedia_likes ALTER COLUMN user_id SET NOT NULL;

  -- Convert venue_bookings.booked_by
  ALTER TABLE venue_bookings ADD COLUMN IF NOT EXISTS booked_by_uuid UUID;
  UPDATE venue_bookings vb
  SET booked_by_uuid = m.new_id
  FROM _user_id_mapping m
  WHERE vb.booked_by::text = m.old_id::text;
  ALTER TABLE venue_bookings DROP COLUMN IF EXISTS booked_by;
  ALTER TABLE venue_bookings RENAME COLUMN booked_by_uuid TO booked_by;
  ALTER TABLE venue_bookings ALTER COLUMN booked_by SET NOT NULL;

  -- Convert events.organizer_id (if exists)
  IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'events' AND column_name = 'organizer_id') THEN
    ALTER TABLE events ADD COLUMN IF NOT EXISTS organizer_id_uuid UUID;
    UPDATE events e
    SET organizer_id_uuid = m.new_id
    FROM _user_id_mapping m
    WHERE e.organizer_id::text = m.old_id::text;
    ALTER TABLE events DROP COLUMN IF EXISTS organizer_id;
    ALTER TABLE events RENAME COLUMN organizer_id_uuid TO organizer_id;
  END IF;

END $$;

-- Step 8: Convert users.id from integer to UUID
ALTER TABLE public.users DROP CONSTRAINT IF EXISTS users_pkey;
ALTER TABLE public.users DROP COLUMN IF EXISTS id;
ALTER TABLE public.users RENAME COLUMN id_uuid TO id;
ALTER TABLE public.users ALTER COLUMN id SET NOT NULL;
ALTER TABLE public.users ADD PRIMARY KEY (id);

-- Step 9: Recreate all foreign key constraints with UUID
ALTER TABLE event_requests
  ADD CONSTRAINT event_requests_requester_id_fkey 
  FOREIGN KEY (requester_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE event_requests
  ADD CONSTRAINT event_requests_reviewed_by_fkey 
  FOREIGN KEY (reviewed_by) REFERENCES public.users(id) ON DELETE SET NULL;

ALTER TABLE event_registrations
  ADD CONSTRAINT event_registrations_participant_id_fkey 
  FOREIGN KEY (participant_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE event_favorites
  ADD CONSTRAINT event_favorites_user_id_fkey 
  FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE notifications
  ADD CONSTRAINT notifications_user_id_fkey 
  FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE reports
  ADD CONSTRAINT reports_reporter_id_fkey 
  FOREIGN KEY (reporter_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE report_messages
  ADD CONSTRAINT report_messages_sender_id_fkey 
  FOREIGN KEY (sender_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE program_flows
  ADD CONSTRAINT program_flows_organizer_id_fkey 
  FOREIGN KEY (organizer_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE multimedia_posts
  ADD CONSTRAINT multimedia_posts_user_id_fkey 
  FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE multimedia_comments
  ADD CONSTRAINT multimedia_comments_user_id_fkey 
  FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE multimedia_likes
  ADD CONSTRAINT multimedia_likes_user_id_fkey 
  FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE venue_bookings
  ADD CONSTRAINT venue_bookings_booked_by_fkey 
  FOREIGN KEY (booked_by) REFERENCES public.users(id) ON DELETE CASCADE;

-- Step 10: Recreate RLS policies with UUID
CREATE POLICY "Users manage own requests" ON event_requests
  FOR ALL USING (requester_id = auth.uid());

CREATE POLICY "Admins can view all requests" ON event_requests
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.users 
      WHERE id = auth.uid() 
      AND role = 'admin'
    )
  );

CREATE POLICY "Users can view own registrations" ON event_registrations
  FOR SELECT USING (participant_id = auth.uid());

CREATE POLICY "Users can register for events" ON event_registrations
  FOR INSERT WITH CHECK (participant_id = auth.uid());

CREATE POLICY "Users can update own registrations" ON event_registrations
  FOR UPDATE USING (participant_id = auth.uid());

CREATE POLICY "Users can delete own registrations" ON event_registrations
  FOR DELETE USING (participant_id = auth.uid());

CREATE POLICY "Admins can view all registrations" ON event_registrations
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM public.users 
      WHERE id = auth.uid() 
      AND role IN ('admin', 'organizer')
    )
  );

CREATE POLICY "Users can manage own favorites" ON event_favorites
  FOR ALL USING (user_id = auth.uid());

CREATE POLICY "Users can view own notifications" ON notifications
  FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "System can create notifications" ON notifications
  FOR INSERT WITH CHECK (true);

CREATE POLICY "Users can update own notifications" ON notifications
  FOR UPDATE USING (user_id = auth.uid());

CREATE POLICY "Users can view their own reports" ON reports
  FOR SELECT USING (
    auth.uid() = reporter_id OR 
    EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'admin')
  );

CREATE POLICY "Users can create their own reports" ON reports
  FOR INSERT WITH CHECK (auth.uid() = reporter_id);

CREATE POLICY "Admins can update reports" ON reports
  FOR UPDATE USING (
    EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'admin')
  );

CREATE POLICY "Users can view messages from their reports" ON report_messages
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM reports WHERE id = report_id AND reporter_id = auth.uid()) OR
    EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'admin')
  );

CREATE POLICY "Users and admins can create messages" ON report_messages
  FOR INSERT WITH CHECK (
    auth.uid() = sender_id AND (
      EXISTS (SELECT 1 FROM reports WHERE id = report_id AND reporter_id = auth.uid()) OR
      EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'admin')
    )
  );

-- Step 11: Clean up mapping table
DROP TABLE IF EXISTS _user_id_mapping;

-- Step 12: Add UUID constraint check
ALTER TABLE event_requests 
  DROP CONSTRAINT IF EXISTS event_requests_requester_id_uuid_check;

ALTER TABLE event_requests 
  ADD CONSTRAINT event_requests_requester_id_uuid_check 
  CHECK (requester_id::text ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');
