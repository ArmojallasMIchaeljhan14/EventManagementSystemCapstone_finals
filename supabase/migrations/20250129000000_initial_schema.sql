-- ===================================================================
-- INITIAL SCHEMA - Core Tables and Extensions
-- Migration: 20250129000000_initial_schema.sql
-- ===================================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ===================================================================
-- 1. EXTEND EXISTING TABLES (users, events, notifications)
-- ===================================================================

-- Extend users table (assumes auth.users exists, extends public.users if needed)
DO $$
BEGIN
  -- Create public.users if it doesn't exist (for custom user data)
  IF NOT EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'users') THEN
    CREATE TABLE public.users (
      id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
      name TEXT,
      email TEXT,
      role TEXT DEFAULT 'participant' CHECK (role IN ('admin', 'organizer', 'participant')),
      profile_image_url TEXT,
      phone VARCHAR(20),
      department VARCHAR(100),
      year_level VARCHAR(10),
      student_id VARCHAR(50),
      is_active BOOLEAN DEFAULT TRUE,
      email_verified BOOLEAN DEFAULT FALSE,
      created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
      updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
    );
  ELSE
    -- Add missing columns if table exists
    ALTER TABLE public.users ADD COLUMN IF NOT EXISTS profile_image_url TEXT;
    ALTER TABLE public.users ADD COLUMN IF NOT EXISTS phone VARCHAR(20);
    ALTER TABLE public.users ADD COLUMN IF NOT EXISTS department VARCHAR(100);
    ALTER TABLE public.users ADD COLUMN IF NOT EXISTS year_level VARCHAR(10);
    ALTER TABLE public.users ADD COLUMN IF NOT EXISTS student_id VARCHAR(50);
    ALTER TABLE public.users ADD COLUMN IF NOT EXISTS is_active BOOLEAN DEFAULT TRUE;
    ALTER TABLE public.users ADD COLUMN IF NOT EXISTS email_verified BOOLEAN DEFAULT FALSE;
  END IF;
END $$;

-- Extend events table (add columns if table already exists)
DO $$
BEGIN
  IF EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'events') THEN
    ALTER TABLE events ADD COLUMN IF NOT EXISTS budget_allocated DECIMAL(10,2) DEFAULT 0;
    ALTER TABLE events ADD COLUMN IF NOT EXISTS registration_deadline DATE;
    ALTER TABLE events ADD COLUMN IF NOT EXISTS is_featured BOOLEAN DEFAULT FALSE;
    ALTER TABLE events ADD COLUMN IF NOT EXISTS image_url TEXT;
  END IF;
END $$;

-- Extend notifications table (add columns if table already exists)
DO $$
BEGIN
  IF EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'notifications') THEN
    ALTER TABLE notifications ADD COLUMN IF NOT EXISTS related_request_id UUID;
    ALTER TABLE notifications ADD COLUMN IF NOT EXISTS action_url TEXT;
    ALTER TABLE notifications ADD COLUMN IF NOT EXISTS priority VARCHAR(20) DEFAULT 'normal';
    ALTER TABLE notifications ADD COLUMN IF NOT EXISTS expires_at TIMESTAMP WITH TIME ZONE;
  END IF;
END $$;

-- ===================================================================
-- 2. CREATE CORE TABLES
-- ===================================================================

-- Events Table (if not exists from Supabase template)
CREATE TABLE IF NOT EXISTS events (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  title VARCHAR(255) NOT NULL,
  description TEXT,
  date DATE NOT NULL,
  time TIME,
  venue VARCHAR(255),
  organizer_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  organizer_name VARCHAR(255),
  current_participants INTEGER DEFAULT 0,
  max_participants INTEGER DEFAULT 100,
  status VARCHAR(50) DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected', 'completed', 'cancelled')),
  event_type VARCHAR(100),
  budget_allocated DECIMAL(10,2) DEFAULT 0,
  registration_deadline DATE,
  is_featured BOOLEAN DEFAULT FALSE,
  image_url TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL
);

-- Notifications Table (if not exists from Supabase template)
CREATE TABLE IF NOT EXISTS notifications (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title VARCHAR(255) NOT NULL,
  message TEXT NOT NULL,
  type VARCHAR(50) DEFAULT 'announcement',
  is_read BOOLEAN DEFAULT FALSE,
  related_event_id UUID REFERENCES events(id) ON DELETE SET NULL,
  related_request_id UUID,
  action_url TEXT,
  priority VARCHAR(20) DEFAULT 'normal',
  expires_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL
);

-- Event Requests Table
CREATE TABLE IF NOT EXISTS event_requests (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  requester_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title VARCHAR(255) NOT NULL,
  description TEXT NOT NULL,
  date DATE NOT NULL,
  time TIME NOT NULL,
  venue VARCHAR(255) NOT NULL,
  event_type VARCHAR(100) NOT NULL,
  expected_participants INTEGER DEFAULT 50,
  requirements TEXT,
  budget_estimate DECIMAL(10,2),
  request_reason TEXT NOT NULL,
  status VARCHAR(50) DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected', 'under_review', 'cancelled')),
  admin_comments TEXT,
  reviewed_by UUID REFERENCES auth.users(id),
  reviewed_at TIMESTAMP WITH TIME ZONE,
  approved_event_id UUID REFERENCES events(id) ON DELETE SET NULL,
  rejection_reason TEXT,
  priority_score INTEGER DEFAULT 0,
  form_data JSONB,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL
);

-- Add missing columns if table already exists with different schema
DO $$
BEGIN
  IF EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'event_requests') THEN
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS requester_id UUID REFERENCES auth.users(id) ON DELETE CASCADE;
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS title VARCHAR(255);
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS description TEXT;
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS date DATE;
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS time TIME;
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS venue VARCHAR(255);
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS event_type VARCHAR(100);
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS expected_participants INTEGER DEFAULT 50;
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS requirements TEXT;
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS budget_estimate DECIMAL(10,2);
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS request_reason TEXT;
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS status VARCHAR(50) DEFAULT 'pending';
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS admin_comments TEXT;
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS reviewed_by UUID REFERENCES auth.users(id);
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS reviewed_at TIMESTAMP WITH TIME ZONE;
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS approved_event_id UUID REFERENCES events(id) ON DELETE SET NULL;
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS rejection_reason TEXT;
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS priority_score INTEGER DEFAULT 0;
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS form_data JSONB;
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW();
    ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW();
  END IF;
END $$;

-- Venues Table
CREATE TABLE IF NOT EXISTS venues (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  description TEXT,
  capacity INTEGER NOT NULL,
  location VARCHAR(255),
  venue_type VARCHAR(50) CHECK (venue_type IN ('indoor', 'outdoor', 'auditorium', 'classroom', 'gymnasium', 'field')),
  facilities TEXT[],
  hourly_rate DECIMAL(10,2) DEFAULT 0,
  contact_person VARCHAR(255),
  contact_phone VARCHAR(20),
  booking_rules TEXT,
  is_active BOOLEAN DEFAULT TRUE,
  image_url TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL
);

-- Venue Bookings Table
CREATE TABLE IF NOT EXISTS venue_bookings (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  venue_id UUID NOT NULL REFERENCES venues(id) ON DELETE CASCADE,
  event_id UUID REFERENCES events(id) ON DELETE SET NULL,
  request_id UUID REFERENCES event_requests(id) ON DELETE SET NULL,
  booked_by UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  booking_date DATE NOT NULL,
  start_time TIME NOT NULL,
  end_time TIME NOT NULL,
  status VARCHAR(50) DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'cancelled', 'completed')),
  purpose TEXT,
  special_requirements TEXT,
  total_cost DECIMAL(10,2) DEFAULT 0,
  payment_status VARCHAR(50) DEFAULT 'pending' CHECK (payment_status IN ('pending', 'paid', 'waived', 'refunded')),
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL
);

-- ===================================================================
-- 3. ENABLE RLS FOR EVENTS AND NOTIFICATIONS
-- ===================================================================

ALTER TABLE events ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

-- Basic RLS policies for events
DROP POLICY IF EXISTS "Public can view approved events" ON events;
CREATE POLICY "Public can view approved events" ON events
  FOR SELECT USING (status = 'approved');

DROP POLICY IF EXISTS "Authenticated users can create events" ON events;
CREATE POLICY "Authenticated users can create events" ON events
  FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Users can update own events" ON events;
CREATE POLICY "Users can update own events" ON events
  FOR UPDATE USING (organizer_id = auth.uid());

-- Basic RLS policies for notifications
DROP POLICY IF EXISTS "Users can view own notifications" ON notifications;
CREATE POLICY "Users can view own notifications" ON notifications
  FOR SELECT USING (user_id = auth.uid());

DROP POLICY IF EXISTS "System can create notifications" ON notifications;
CREATE POLICY "System can create notifications" ON notifications
  FOR INSERT WITH CHECK (true);

DROP POLICY IF EXISTS "Users can update own notifications" ON notifications;
CREATE POLICY "Users can update own notifications" ON notifications
  FOR UPDATE USING (user_id = auth.uid());

-- ===================================================================
-- 4. CREATE INDEXES
-- ===================================================================

CREATE INDEX IF NOT EXISTS idx_users_role ON public.users(role);
CREATE INDEX IF NOT EXISTS idx_users_email ON public.users(email);
CREATE INDEX IF NOT EXISTS idx_users_active ON public.users(is_active);

CREATE INDEX IF NOT EXISTS idx_events_organizer ON events(organizer_id);
CREATE INDEX IF NOT EXISTS idx_events_status ON events(status);
CREATE INDEX IF NOT EXISTS idx_events_date ON events(date);
CREATE INDEX IF NOT EXISTS idx_events_type ON events(event_type);
CREATE INDEX IF NOT EXISTS idx_events_featured ON events(is_featured);

CREATE INDEX IF NOT EXISTS idx_notifications_user ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_unread ON notifications(user_id, is_read);
CREATE INDEX IF NOT EXISTS idx_notifications_type ON notifications(type);

-- Create indexes only if columns exist
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'event_requests' AND column_name = 'requester_id') THEN
    CREATE INDEX IF NOT EXISTS idx_event_requests_requester ON event_requests(requester_id);
  END IF;
  IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'event_requests' AND column_name = 'status') THEN
    CREATE INDEX IF NOT EXISTS idx_event_requests_status ON event_requests(status);
  END IF;
  IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'event_requests' AND column_name = 'date') THEN
    CREATE INDEX IF NOT EXISTS idx_event_requests_date ON event_requests(date);
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_venues_active ON venues(is_active);
CREATE INDEX IF NOT EXISTS idx_venues_type ON venues(venue_type);

-- ===================================================================
-- 5. ENABLE RLS FOR NEW TABLES
-- ===================================================================

ALTER TABLE event_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE venues ENABLE ROW LEVEL SECURITY;
ALTER TABLE venue_bookings ENABLE ROW LEVEL SECURITY;

-- ===================================================================
-- 6. CREATE RLS POLICIES FOR NEW TABLES
-- ===================================================================

-- Event Requests Policies
DROP POLICY IF EXISTS "Users manage own requests" ON event_requests;
CREATE POLICY "Users manage own requests" ON event_requests
  FOR ALL USING (requester_id = auth.uid());

DROP POLICY IF EXISTS "Admins can view all requests" ON event_requests;
CREATE POLICY "Admins can view all requests" ON event_requests
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.users 
      WHERE id::text = auth.uid()::text
      AND role = 'admin'
    )
  );

-- Venues Policies
DROP POLICY IF EXISTS "Public view active venues" ON venues;
CREATE POLICY "Public view active venues" ON venues
  FOR SELECT USING (is_active = true);

DROP POLICY IF EXISTS "Authenticated users can manage venues" ON venues;
CREATE POLICY "Authenticated users can manage venues" ON venues
  FOR ALL USING (auth.uid() IS NOT NULL);

-- Venue Bookings Policies
DROP POLICY IF EXISTS "Users manage own bookings" ON venue_bookings;
CREATE POLICY "Users manage own bookings" ON venue_bookings
  FOR ALL USING (booked_by = auth.uid());

-- ===================================================================
-- 7. ADD FOREIGN KEY CONSTRAINTS
-- ===================================================================

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.table_constraints 
        WHERE constraint_name = 'notifications_related_request_id_fkey'
    ) THEN
        ALTER TABLE notifications ADD CONSTRAINT notifications_related_request_id_fkey 
        FOREIGN KEY (related_request_id) REFERENCES event_requests(id) ON DELETE SET NULL;
    END IF;
END $$;
