-- ===================================================================
-- REGISTRATION SYSTEM - Event Registrations and Favorites
-- Migration: 20250129000001_registration_system.sql
-- ===================================================================

-- Create event_registrations table
CREATE TABLE IF NOT EXISTS event_registrations (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  event_id UUID NOT NULL REFERENCES events(id) ON DELETE CASCADE,
  participant_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  registration_date TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL,
  attendance_status VARCHAR(20) DEFAULT 'registered' CHECK (attendance_status IN ('registered', 'attended', 'absent', 'cancelled')),
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL,
  UNIQUE(event_id, participant_id)
);

-- Create event_favorites table
CREATE TABLE IF NOT EXISTS event_favorites (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  event_id UUID NOT NULL REFERENCES events(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL,
  UNIQUE(event_id, user_id)
);

-- ===================================================================
-- CREATE TRIGGER FUNCTION FOR PARTICIPANT COUNT
-- ===================================================================

CREATE OR REPLACE FUNCTION update_event_participant_count()
RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    UPDATE events 
    SET current_participants = (
      SELECT COUNT(*) 
      FROM event_registrations 
      WHERE event_id = NEW.event_id 
      AND COALESCE(attendance_status, 'registered') = 'registered'
    )
    WHERE id = NEW.event_id;
    RETURN NEW;
    
  ELSIF TG_OP = 'DELETE' THEN
    UPDATE events 
    SET current_participants = (
      SELECT COUNT(*) 
      FROM event_registrations 
      WHERE event_id = OLD.event_id 
      AND COALESCE(attendance_status, 'registered') = 'registered'
    )
    WHERE id = OLD.event_id;
    RETURN OLD;
    
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE events 
    SET current_participants = (
      SELECT COUNT(*) 
      FROM event_registrations 
      WHERE event_id = NEW.event_id 
      AND COALESCE(attendance_status, 'registered') = 'registered'
    )
    WHERE id = NEW.event_id;
    RETURN NEW;
  END IF;
  
  RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Create trigger
DROP TRIGGER IF EXISTS trigger_update_participant_count ON event_registrations;
CREATE TRIGGER trigger_update_participant_count
  AFTER INSERT OR UPDATE OR DELETE ON event_registrations
  FOR EACH ROW
  EXECUTE FUNCTION update_event_participant_count();

-- ===================================================================
-- ENABLE RLS
-- ===================================================================

ALTER TABLE event_registrations ENABLE ROW LEVEL SECURITY;
ALTER TABLE event_favorites ENABLE ROW LEVEL SECURITY;

-- ===================================================================
-- CREATE RLS POLICIES
-- ===================================================================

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
      WHERE id::text = auth.uid()::text
      AND role IN ('admin', 'organizer')
    )
  );

-- Event Favorites Policies
DROP POLICY IF EXISTS "Users can manage own favorites" ON event_favorites;
CREATE POLICY "Users can manage own favorites" ON event_favorites
  FOR ALL USING (user_id = auth.uid());

-- ===================================================================
-- CREATE INDEXES
-- ===================================================================

CREATE INDEX IF NOT EXISTS idx_event_registrations_event_id ON event_registrations(event_id);
CREATE INDEX IF NOT EXISTS idx_event_registrations_participant_id ON event_registrations(participant_id);
CREATE INDEX IF NOT EXISTS idx_event_registrations_status ON event_registrations(attendance_status);
CREATE INDEX IF NOT EXISTS idx_event_favorites_event_id ON event_favorites(event_id);
CREATE INDEX IF NOT EXISTS idx_event_favorites_user_id ON event_favorites(user_id);

-- ===================================================================
-- REGISTRATION HELPER FUNCTIONS
-- ===================================================================

-- Function to register a participant for an event
CREATE OR REPLACE FUNCTION register_for_event(
  p_event_id UUID,
  p_participant_id UUID
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_current_participants INTEGER;
  v_max_participants INTEGER;
  v_registration_exists BOOLEAN;
  result JSON;
BEGIN
  -- Check if user is already registered
  SELECT EXISTS(
    SELECT 1 FROM event_registrations 
    WHERE event_id = p_event_id AND participant_id = p_participant_id
  ) INTO v_registration_exists;
  
  IF v_registration_exists THEN
    result := json_build_object(
      'success', false,
      'message', 'You are already registered for this event'
    );
    RETURN result;
  END IF;
  
  -- Get current and max participants
  SELECT current_participants, max_participants 
  INTO v_current_participants, v_max_participants
  FROM events 
  WHERE id = p_event_id;
  
  -- Check if event is full
  IF v_current_participants >= v_max_participants THEN
    result := json_build_object(
      'success', false,
      'message', 'Event is full. Maximum participants reached.'
    );
    RETURN result;
  END IF;
  
  -- Register the participant
  INSERT INTO event_registrations (
    event_id,
    participant_id,
    registration_date,
    attendance_status
  ) VALUES (
    p_event_id,
    p_participant_id,
    NOW(),
    'registered'
  );
  
  result := json_build_object(
    'success', true,
    'message', 'Successfully registered for the event!'
  );
  
  RETURN result;
END;
$$;

-- Function to unregister from an event
CREATE OR REPLACE FUNCTION unregister_from_event(
  p_event_id UUID,
  p_participant_id UUID
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  result JSON;
BEGIN
  -- Remove the registration
  DELETE FROM event_registrations 
  WHERE event_id = p_event_id AND participant_id = p_participant_id;
  
  IF FOUND THEN
    result := json_build_object(
      'success', true,
      'message', 'Successfully unregistered from the event'
    );
  ELSE
    result := json_build_object(
      'success', false,
      'message', 'Registration not found'
    );
  END IF;
  
  RETURN result;
END;
$$;

-- Grant execute permissions
GRANT EXECUTE ON FUNCTION register_for_event(UUID, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION unregister_from_event(UUID, UUID) TO authenticated;
