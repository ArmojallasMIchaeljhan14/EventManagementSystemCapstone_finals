-- ===================================================================
-- RECREATE ALL RLS POLICIES FOR UUID
-- Migration: 20250129000015_recreate_all_rls_policies.sql
-- ===================================================================
-- Recreate all RLS policies that were dropped during UUID conversion

-- Event Requests Policies
DROP POLICY IF EXISTS "Users manage own requests" ON event_requests;
CREATE POLICY "Users manage own requests" ON event_requests
  FOR ALL USING (requester_id = auth.uid());

DROP POLICY IF EXISTS "Admins can view all requests" ON event_requests;
CREATE POLICY "Admins can view all requests" ON event_requests
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.users 
      WHERE id = auth.uid() 
      AND role = 'admin'
    )
  );

-- Event Registrations Policies
DROP POLICY IF EXISTS "Users can view own registrations" ON event_registrations;
CREATE POLICY "Users can view own registrations" ON event_registrations
  FOR SELECT USING (participant_id = auth.uid());

DROP POLICY IF EXISTS "Users can register for events" ON event_registrations;
CREATE POLICY "Users can register for events" ON event_registrations
  FOR INSERT WITH CHECK (participant_id = auth.uid());

DROP POLICY IF EXISTS "Users can update own registrations" ON event_registrations;
CREATE POLICY "Users can update own registrations" ON event_registrations
  FOR UPDATE USING (participant_id = auth.uid());

DROP POLICY IF EXISTS "Users can delete own registrations" ON event_registrations;
CREATE POLICY "Users can delete own registrations" ON event_registrations
  FOR DELETE USING (participant_id = auth.uid());

DROP POLICY IF EXISTS "Admins can view all registrations" ON event_registrations;
CREATE POLICY "Admins can view all registrations" ON event_registrations
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM public.users 
      WHERE id = auth.uid() 
      AND role IN ('admin', 'organizer')
    )
  );

-- Event Favorites Policies
DROP POLICY IF EXISTS "Users can manage own favorites" ON event_favorites;
CREATE POLICY "Users can manage own favorites" ON event_favorites
  FOR ALL USING (user_id = auth.uid());

-- Notifications Policies
DROP POLICY IF EXISTS "Users can view own notifications" ON notifications;
CREATE POLICY "Users can view own notifications" ON notifications
  FOR SELECT USING (user_id = auth.uid());

DROP POLICY IF EXISTS "System can create notifications" ON notifications;
CREATE POLICY "System can create notifications" ON notifications
  FOR INSERT WITH CHECK (true);

DROP POLICY IF EXISTS "Users can update own notifications" ON notifications;
CREATE POLICY "Users can update own notifications" ON notifications
  FOR UPDATE USING (user_id = auth.uid());

-- Reports Policies
DROP POLICY IF EXISTS "Users can view their own reports" ON reports;
CREATE POLICY "Users can view their own reports" ON reports
  FOR SELECT USING (
    auth.uid() = reporter_id OR 
    EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'admin')
  );

DROP POLICY IF EXISTS "Users can create their own reports" ON reports;
CREATE POLICY "Users can create their own reports" ON reports
  FOR INSERT WITH CHECK (auth.uid() = reporter_id);

DROP POLICY IF EXISTS "Admins can update reports" ON reports;
CREATE POLICY "Admins can update reports" ON reports
  FOR UPDATE USING (
    EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'admin')
  );

-- Report Messages Policies
DROP POLICY IF EXISTS "Users can view messages from their reports" ON report_messages;
CREATE POLICY "Users can view messages from their reports" ON report_messages
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM reports WHERE id = report_id AND reporter_id = auth.uid()) OR
    EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'admin')
  );

DROP POLICY IF EXISTS "Users and admins can create messages" ON report_messages;
CREATE POLICY "Users and admins can create messages" ON report_messages
  FOR INSERT WITH CHECK (
    auth.uid() = sender_id AND (
      EXISTS (SELECT 1 FROM reports WHERE id = report_id AND reporter_id = auth.uid()) OR
      EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'admin')
    )
  );

-- Multimedia Policies (from migration 20250129000003)
DROP POLICY IF EXISTS "Public read access" ON multimedia_posts;
CREATE POLICY "Public read access" ON multimedia_posts
  FOR SELECT USING (true);

DROP POLICY IF EXISTS "Authenticated users can create posts" ON multimedia_posts;
CREATE POLICY "Authenticated users can create posts" ON multimedia_posts
  FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Users can update own posts" ON multimedia_posts;
CREATE POLICY "Users can update own posts" ON multimedia_posts
  FOR UPDATE USING (user_id = auth.uid());

DROP POLICY IF EXISTS "Users can delete own posts" ON multimedia_posts;
CREATE POLICY "Users can delete own posts" ON multimedia_posts
  FOR DELETE USING (user_id = auth.uid());

DROP POLICY IF EXISTS "Public read comments" ON multimedia_comments;
CREATE POLICY "Public read comments" ON multimedia_comments
  FOR SELECT USING (true);

DROP POLICY IF EXISTS "Authenticated users can comment" ON multimedia_comments;
CREATE POLICY "Authenticated users can comment" ON multimedia_comments
  FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Public read likes" ON multimedia_likes;
CREATE POLICY "Public read likes" ON multimedia_likes
  FOR SELECT USING (true);

DROP POLICY IF EXISTS "Authenticated users can like" ON multimedia_likes;
CREATE POLICY "Authenticated users can like" ON multimedia_likes
  FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

-- Program Flow Policies (from migration 20250129000002)
DROP POLICY IF EXISTS "Enable read access for all users" ON program_flows;
CREATE POLICY "Enable read access for all users" ON program_flows
  FOR SELECT USING (true);

DROP POLICY IF EXISTS "Enable insert for authenticated users" ON program_flows;
CREATE POLICY "Enable insert for authenticated users" ON program_flows
  FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Enable update for authenticated users" ON program_flows;
CREATE POLICY "Enable update for authenticated users" ON program_flows
  FOR UPDATE USING (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Enable delete for authenticated users" ON program_flows;
CREATE POLICY "Enable delete for authenticated users" ON program_flows
  FOR DELETE USING (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Enable read access for all users" ON program_flow_activities;
CREATE POLICY "Enable read access for all users" ON program_flow_activities
  FOR SELECT USING (true);

DROP POLICY IF EXISTS "Enable insert for authenticated users" ON program_flow_activities;
CREATE POLICY "Enable insert for authenticated users" ON program_flow_activities
  FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Enable update for authenticated users" ON program_flow_activities;
CREATE POLICY "Enable update for authenticated users" ON program_flow_activities
  FOR UPDATE USING (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Enable delete for authenticated users" ON program_flow_activities;
CREATE POLICY "Enable delete for authenticated users" ON program_flow_activities
  FOR DELETE USING (auth.uid() IS NOT NULL);

-- Venue Bookings Policies
DROP POLICY IF EXISTS "Users manage own bookings" ON venue_bookings;
CREATE POLICY "Users manage own bookings" ON venue_bookings
  FOR ALL USING (booked_by = auth.uid());

-- Events Policies (if organizer_id exists)
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public'
    AND table_name = 'events'
    AND column_name = 'organizer_id'
  ) THEN
    CREATE POLICY "Users can update own events" ON events
      FOR UPDATE USING (organizer_id = auth.uid());
  END IF;
END $$;
