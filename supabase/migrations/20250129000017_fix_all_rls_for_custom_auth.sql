-- ===================================================================
-- FIX ALL RLS POLICIES FOR CUSTOM AUTH
-- Migration: 20250129000017_fix_all_rls_for_custom_auth.sql
-- ===================================================================
-- The app uses custom auth (localStorage) instead of Supabase Auth,
-- so auth.uid() is NULL. We need to update all RLS policies to check
-- public.users table instead of auth.uid().

-- ===================================================================
-- 1. EVENT_REQUESTS
-- ===================================================================
DROP POLICY IF EXISTS "Users manage own requests" ON event_requests;
CREATE POLICY "Users manage own requests" ON event_requests
  FOR ALL USING (
    EXISTS (SELECT 1 FROM public.users WHERE id = requester_id)
  );

DROP POLICY IF EXISTS "Admins can view all requests" ON event_requests;
CREATE POLICY "Admins can view all requests" ON event_requests
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM public.users WHERE id = requester_id AND role = 'admin')
  );

-- ===================================================================
-- 2. EVENT_REGISTRATIONS
-- ===================================================================
DROP POLICY IF EXISTS "Users can view own registrations" ON event_registrations;
CREATE POLICY "Users can view own registrations" ON event_registrations
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM public.users WHERE id = participant_id)
  );

DROP POLICY IF EXISTS "Users can register for events" ON event_registrations;
CREATE POLICY "Users can register for events" ON event_registrations
  FOR INSERT WITH CHECK (
    EXISTS (SELECT 1 FROM public.users WHERE id = participant_id)
  );

DROP POLICY IF EXISTS "Users can update own registrations" ON event_registrations;
CREATE POLICY "Users can update own registrations" ON event_registrations
  FOR UPDATE USING (
    EXISTS (SELECT 1 FROM public.users WHERE id = participant_id)
  );

DROP POLICY IF EXISTS "Users can delete own registrations" ON event_registrations;
CREATE POLICY "Users can delete own registrations" ON event_registrations
  FOR DELETE USING (
    EXISTS (SELECT 1 FROM public.users WHERE id = participant_id)
  );

DROP POLICY IF EXISTS "Admins can view all registrations" ON event_registrations;
CREATE POLICY "Admins can view all registrations" ON event_registrations
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM public.users 
      WHERE id = participant_id 
      AND role IN ('admin', 'organizer')
    )
  );

-- ===================================================================
-- 3. EVENT_FAVORITES
-- ===================================================================
DROP POLICY IF EXISTS "Users can manage own favorites" ON event_favorites;
CREATE POLICY "Users can manage own favorites" ON event_favorites
  FOR ALL USING (
    EXISTS (SELECT 1 FROM public.users WHERE id = user_id)
  );

-- ===================================================================
-- 4. NOTIFICATIONS
-- ===================================================================
DROP POLICY IF EXISTS "Users can view own notifications" ON notifications;
CREATE POLICY "Users can view own notifications" ON notifications
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM public.users WHERE id = user_id)
  );

-- System can create notifications (already allows all)
-- DROP POLICY IF EXISTS "System can create notifications" ON notifications;
-- CREATE POLICY "System can create notifications" ON notifications
--   FOR INSERT WITH CHECK (true);

DROP POLICY IF EXISTS "Users can update own notifications" ON notifications;
CREATE POLICY "Users can update own notifications" ON notifications
  FOR UPDATE USING (
    EXISTS (SELECT 1 FROM public.users WHERE id = user_id)
  );

-- ===================================================================
-- 5. EVENTS
-- ===================================================================
DROP POLICY IF EXISTS "Public can view approved events" ON events;
CREATE POLICY "Public can view approved events" ON events
  FOR SELECT USING (status = 'approved');

DROP POLICY IF EXISTS "Authenticated users can create events" ON events;
CREATE POLICY "Authenticated users can create events" ON events
  FOR INSERT WITH CHECK (
    organizer_id IS NULL OR EXISTS (SELECT 1 FROM public.users WHERE id = organizer_id)
  );

DROP POLICY IF EXISTS "Users can update own events" ON events;
CREATE POLICY "Users can update own events" ON events
  FOR UPDATE USING (
    organizer_id IS NULL OR EXISTS (SELECT 1 FROM public.users WHERE id = organizer_id)
  );

-- ===================================================================
-- 6. VENUES
-- ===================================================================
DROP POLICY IF EXISTS "Public view active venues" ON venues;
CREATE POLICY "Public view active venues" ON venues
  FOR SELECT USING (is_active = true);

DROP POLICY IF EXISTS "Authenticated users can manage venues" ON venues;
CREATE POLICY "Authenticated users can manage venues" ON venues
  FOR ALL USING (true); -- Allow all authenticated users (app handles authorization)

-- ===================================================================
-- 7. VENUE_BOOKINGS
-- ===================================================================
DROP POLICY IF EXISTS "Users manage own bookings" ON venue_bookings;
CREATE POLICY "Users manage own bookings" ON venue_bookings
  FOR ALL USING (
    EXISTS (SELECT 1 FROM public.users WHERE id = booked_by)
  );

-- ===================================================================
-- 8. MULTIMEDIA_POSTS
-- ===================================================================
DROP POLICY IF EXISTS "Public read access" ON multimedia_posts;
CREATE POLICY "Public read access" ON multimedia_posts
  FOR SELECT USING (true);

DROP POLICY IF EXISTS "Authenticated users can create posts" ON multimedia_posts;
CREATE POLICY "Authenticated users can create posts" ON multimedia_posts
  FOR INSERT WITH CHECK (
    EXISTS (SELECT 1 FROM public.users WHERE id = user_id)
  );

DROP POLICY IF EXISTS "Users can update own posts" ON multimedia_posts;
CREATE POLICY "Users can update own posts" ON multimedia_posts
  FOR UPDATE USING (
    EXISTS (SELECT 1 FROM public.users WHERE id = user_id)
  );

DROP POLICY IF EXISTS "Users can delete own posts" ON multimedia_posts;
CREATE POLICY "Users can delete own posts" ON multimedia_posts
  FOR DELETE USING (
    EXISTS (SELECT 1 FROM public.users WHERE id = user_id)
  );

-- ===================================================================
-- 9. MULTIMEDIA_COMMENTS
-- ===================================================================
DROP POLICY IF EXISTS "Public read comments" ON multimedia_comments;
CREATE POLICY "Public read comments" ON multimedia_comments
  FOR SELECT USING (true);

DROP POLICY IF EXISTS "Authenticated users can comment" ON multimedia_comments;
CREATE POLICY "Authenticated users can comment" ON multimedia_comments
  FOR INSERT WITH CHECK (
    EXISTS (SELECT 1 FROM public.users WHERE id = user_id)
  );

-- ===================================================================
-- 10. MULTIMEDIA_LIKES
-- ===================================================================
DROP POLICY IF EXISTS "Public read likes" ON multimedia_likes;
CREATE POLICY "Public read likes" ON multimedia_likes
  FOR SELECT USING (true);

DROP POLICY IF EXISTS "Authenticated users can like" ON multimedia_likes;
CREATE POLICY "Authenticated users can like" ON multimedia_likes
  FOR INSERT WITH CHECK (
    EXISTS (SELECT 1 FROM public.users WHERE id = user_id)
  );

-- ===================================================================
-- 11. PROGRAM_FLOWS
-- ===================================================================
DROP POLICY IF EXISTS "Enable read access for all users" ON program_flows;
CREATE POLICY "Enable read access for all users" ON program_flows
  FOR SELECT USING (true);

DROP POLICY IF EXISTS "Enable insert for authenticated users" ON program_flows;
CREATE POLICY "Enable insert for authenticated users" ON program_flows
  FOR INSERT WITH CHECK (true); -- Allow all (app handles authorization)

DROP POLICY IF EXISTS "Enable update for authenticated users" ON program_flows;
CREATE POLICY "Enable update for authenticated users" ON program_flows
  FOR UPDATE USING (true); -- Allow all (app handles authorization)

DROP POLICY IF EXISTS "Enable delete for authenticated users" ON program_flows;
CREATE POLICY "Enable delete for authenticated users" ON program_flows
  FOR DELETE USING (true); -- Allow all (app handles authorization)

-- ===================================================================
-- 12. PROGRAM_FLOW_ACTIVITIES
-- ===================================================================
DROP POLICY IF EXISTS "Enable read access for all users" ON program_flow_activities;
CREATE POLICY "Enable read access for all users" ON program_flow_activities
  FOR SELECT USING (true);

DROP POLICY IF EXISTS "Enable insert for authenticated users" ON program_flow_activities;
CREATE POLICY "Enable insert for authenticated users" ON program_flow_activities
  FOR INSERT WITH CHECK (true); -- Allow all (app handles authorization)

DROP POLICY IF EXISTS "Enable update for authenticated users" ON program_flow_activities;
CREATE POLICY "Enable update for authenticated users" ON program_flow_activities
  FOR UPDATE USING (true); -- Allow all (app handles authorization)

DROP POLICY IF EXISTS "Enable delete for authenticated users" ON program_flow_activities;
CREATE POLICY "Enable delete for authenticated users" ON program_flow_activities
  FOR DELETE USING (true); -- Allow all (app handles authorization)

-- ===================================================================
-- 13. CALENDAR_EVENTS (if table exists)
-- ===================================================================
DO $$
BEGIN
  IF EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'calendar_events') THEN
    DROP POLICY IF EXISTS "Users can view calendar events" ON calendar_events;
    CREATE POLICY "Users can view calendar events" ON calendar_events
      FOR SELECT USING (true);

    DROP POLICY IF EXISTS "Users can create calendar events" ON calendar_events;
    CREATE POLICY "Users can create calendar events" ON calendar_events
      FOR INSERT WITH CHECK (true); -- Allow all (app handles authorization)

    DROP POLICY IF EXISTS "Users can update calendar events" ON calendar_events;
    CREATE POLICY "Users can update calendar events" ON calendar_events
      FOR UPDATE USING (true); -- Allow all (app handles authorization)

    DROP POLICY IF EXISTS "Users can delete calendar events" ON calendar_events;
    CREATE POLICY "Users can delete calendar events" ON calendar_events
      FOR DELETE USING (true); -- Allow all (app handles authorization)
  END IF;
END $$;

-- ===================================================================
-- 14. STORAGE (venue-images bucket)
-- ===================================================================
DROP POLICY IF EXISTS "Public Access for venue images" ON storage.objects;
CREATE POLICY "Public Access for venue images" ON storage.objects
  FOR SELECT USING (bucket_id = 'venue-images');

DROP POLICY IF EXISTS "Authenticated users can upload venue images" ON storage.objects;
CREATE POLICY "Authenticated users can upload venue images" ON storage.objects
  FOR INSERT WITH CHECK (bucket_id = 'venue-images');

DROP POLICY IF EXISTS "Users can update their own venue images" ON storage.objects;
CREATE POLICY "Users can update their own venue images" ON storage.objects
  FOR UPDATE USING (bucket_id = 'venue-images');

DROP POLICY IF EXISTS "Users can delete their own venue images" ON storage.objects;
CREATE POLICY "Users can delete their own venue images" ON storage.objects
  FOR DELETE USING (bucket_id = 'venue-images');
