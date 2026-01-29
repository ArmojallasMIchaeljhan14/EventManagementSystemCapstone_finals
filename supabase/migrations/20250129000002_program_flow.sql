-- ===================================================================
-- PROGRAM FLOW SYSTEM
-- Migration: 20250129000002_program_flow.sql
-- ===================================================================

-- Create Program Flows table
CREATE TABLE IF NOT EXISTS program_flows (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id UUID NOT NULL,
  event_title TEXT NOT NULL,
  event_date DATE NOT NULL,
  organizer_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  organizer_name TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  status TEXT DEFAULT 'draft' CHECK (status IN ('draft', 'submitted', 'approved', 'rejected')),
  admin_comments TEXT,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create Program Flow Activities table
CREATE TABLE IF NOT EXISTS program_flow_activities (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  program_flow_id UUID REFERENCES program_flows(id) ON DELETE CASCADE,
  time TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  location TEXT,
  duration INTEGER DEFAULT 60,
  activity_type TEXT DEFAULT 'activity' CHECK (activity_type IN ('opening', 'presentation', 'activity', 'break', 'closing', 'other')),
  order_index INTEGER NOT NULL,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_program_flows_organizer_id ON program_flows(organizer_id);
CREATE INDEX IF NOT EXISTS idx_program_flows_event_id ON program_flows(event_id);
CREATE INDEX IF NOT EXISTS idx_program_flows_status ON program_flows(status);
CREATE INDEX IF NOT EXISTS idx_program_flow_activities_flow_id ON program_flow_activities(program_flow_id);
CREATE INDEX IF NOT EXISTS idx_program_flow_activities_order ON program_flow_activities(program_flow_id, order_index);

-- Enable Row Level Security
ALTER TABLE program_flows ENABLE ROW LEVEL SECURITY;
ALTER TABLE program_flow_activities ENABLE ROW LEVEL SECURITY;

-- Create RLS policies
DROP POLICY IF EXISTS "Enable read access for all users" ON program_flows;
CREATE POLICY "Enable read access for all users" ON program_flows FOR SELECT USING (true);

DROP POLICY IF EXISTS "Enable insert for authenticated users" ON program_flows;
CREATE POLICY "Enable insert for authenticated users" ON program_flows FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Enable update for authenticated users" ON program_flows;
CREATE POLICY "Enable update for authenticated users" ON program_flows FOR UPDATE USING (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Enable delete for authenticated users" ON program_flows;
CREATE POLICY "Enable delete for authenticated users" ON program_flows FOR DELETE USING (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Enable read access for all users" ON program_flow_activities;
CREATE POLICY "Enable read access for all users" ON program_flow_activities FOR SELECT USING (true);

DROP POLICY IF EXISTS "Enable insert for authenticated users" ON program_flow_activities;
CREATE POLICY "Enable insert for authenticated users" ON program_flow_activities FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Enable update for authenticated users" ON program_flow_activities;
CREATE POLICY "Enable update for authenticated users" ON program_flow_activities FOR UPDATE USING (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Enable delete for authenticated users" ON program_flow_activities;
CREATE POLICY "Enable delete for authenticated users" ON program_flow_activities FOR DELETE USING (auth.uid() IS NOT NULL);
