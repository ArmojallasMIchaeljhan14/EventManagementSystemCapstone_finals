-- ===================================================================
-- CALENDAR EVENTS AND OTP SYSTEM
-- Migration: 20250129000005_calendar_and_otp.sql
-- ===================================================================

-- Create calendar_events table
CREATE TABLE IF NOT EXISTS calendar_events (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  title VARCHAR(255) NOT NULL,
  description TEXT,
  date DATE NOT NULL,
  type VARCHAR(100) NOT NULL DEFAULT 'Other',
  created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create OTP table for email authentication
CREATE TABLE IF NOT EXISTS otps (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  email TEXT NOT NULL,
  otp TEXT NOT NULL,
  expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
  used BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_calendar_events_date ON calendar_events(date);
CREATE INDEX IF NOT EXISTS idx_calendar_events_created_by ON calendar_events(created_by);
CREATE INDEX IF NOT EXISTS idx_otps_email ON otps(email);
CREATE INDEX IF NOT EXISTS idx_otps_expires_at ON otps(expires_at);

-- Enable RLS
ALTER TABLE calendar_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE otps ENABLE ROW LEVEL SECURITY;

-- Create RLS policies for calendar_events
DROP POLICY IF EXISTS "calendar_read_policy" ON calendar_events;
CREATE POLICY "calendar_read_policy" ON calendar_events FOR SELECT USING (true);

DROP POLICY IF EXISTS "calendar_insert_policy" ON calendar_events;
CREATE POLICY "calendar_insert_policy" ON calendar_events FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "calendar_update_policy" ON calendar_events;
CREATE POLICY "calendar_update_policy" ON calendar_events FOR UPDATE USING (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "calendar_delete_policy" ON calendar_events;
CREATE POLICY "calendar_delete_policy" ON calendar_events FOR DELETE USING (auth.uid() IS NOT NULL);

-- Create RLS policies for otps
DROP POLICY IF EXISTS "Allow OTP operations" ON otps;
CREATE POLICY "Allow OTP operations" ON otps FOR ALL USING (true);
