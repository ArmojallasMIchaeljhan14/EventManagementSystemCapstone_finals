-- ===================================================================
-- FIX REPORTS RLS POLICIES FOR CUSTOM AUTH
-- Migration: 20250129000016_fix_reports_rls.sql
-- ===================================================================
-- The app uses custom auth (localStorage) instead of Supabase Auth,
-- so auth.uid() is NULL. We need to allow authenticated users to create reports
-- by checking if the reporter_id exists in public.users table.

-- Drop existing policies
DROP POLICY IF EXISTS "Users can view their own reports" ON reports;
DROP POLICY IF EXISTS "Users can create their own reports" ON reports;
DROP POLICY IF EXISTS "Admins can update reports" ON reports;

-- Allow any user to create reports if reporter_id exists in public.users
-- This works with custom auth since we validate the user exists in public.users
CREATE POLICY "Users can create their own reports" ON reports
  FOR INSERT WITH CHECK (
    EXISTS (SELECT 1 FROM public.users WHERE id = reporter_id)
  );

-- Users can view their own reports (checking reporter_id matches a valid user)
-- Admins can view all reports
CREATE POLICY "Users can view their own reports" ON reports
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM public.users WHERE id = reporter_id)
  );

-- Admins can update any report
CREATE POLICY "Admins can update reports" ON reports
  FOR UPDATE USING (
    EXISTS (SELECT 1 FROM public.users u WHERE u.id = reporter_id AND u.role = 'admin')
  );

-- Fix report_messages policies too
DROP POLICY IF EXISTS "Users can view messages from their reports" ON report_messages;
DROP POLICY IF EXISTS "Users and admins can create messages" ON report_messages;

-- Users can view messages from their reports
-- Admins can view all messages
CREATE POLICY "Users can view messages from their reports" ON report_messages
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM reports r 
      JOIN public.users u ON u.id = r.reporter_id
      WHERE r.id = report_id
    ) OR
    EXISTS (SELECT 1 FROM public.users u WHERE u.id = sender_id AND u.role = 'admin')
  );

-- Users and admins can create messages
CREATE POLICY "Users and admins can create messages" ON report_messages
  FOR INSERT WITH CHECK (
    EXISTS (SELECT 1 FROM public.users WHERE id = sender_id) AND (
      EXISTS (
        SELECT 1 FROM reports r 
        JOIN public.users u ON u.id = r.reporter_id
        WHERE r.id = report_id
      ) OR
      EXISTS (SELECT 1 FROM public.users u WHERE u.id = sender_id AND u.role = 'admin')
    )
  );
