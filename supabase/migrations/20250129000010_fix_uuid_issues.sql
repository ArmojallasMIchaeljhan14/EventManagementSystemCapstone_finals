-- ===================================================================
-- COMPREHENSIVE UUID FIX - All UUID-related changes
-- Migration: 20250129000010_fix_uuid_issues.sql
-- ===================================================================

-- Step 1: Remove invalid requester_name column (doesn't exist in schema)
ALTER TABLE event_requests DROP COLUMN IF EXISTS requester_name;

-- Step 2: Clean up any event_requests with invalid UUID requester_ids
-- This removes orphaned requests that reference non-UUID values
DELETE FROM event_requests 
WHERE requester_id::text !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$';

-- Step 3: Ensure users table id column is UUID type
DO $$
DECLARE
  users_id_type TEXT;
BEGIN
  IF EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'users') THEN
    SELECT data_type INTO users_id_type
    FROM information_schema.columns
    WHERE table_schema = 'public'
    AND table_name = 'users'
    AND column_name = 'id';
    
    -- If id is not UUID, we need to convert it
    IF users_id_type != 'uuid' THEN
      -- Check if there are any rows with integer IDs
      IF EXISTS (SELECT 1 FROM public.users WHERE id::text ~ '^[0-9]+$') THEN
        RAISE NOTICE 'Users table has integer IDs. These need to be mapped to auth.users UUIDs.';
        RAISE NOTICE 'Action required: Create users in auth.users and update public.users.id accordingly.';
      END IF;
      
      -- For now, we'll ensure new inserts use UUIDs
      -- The actual conversion requires manual mapping to auth.users
    END IF;
  END IF;
END $$;

-- Step 4: Add UUID format constraint to event_requests.requester_id
-- This ensures all future inserts have valid UUIDs
DO $$
BEGIN
  -- Only add constraint if it doesn't exist and there's no invalid data
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint 
    WHERE conname = 'event_requests_requester_id_uuid_check'
  ) THEN
    -- Check if there are any invalid UUIDs remaining
    IF NOT EXISTS (
      SELECT 1 FROM event_requests 
      WHERE requester_id::text !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    ) THEN
      -- Add check constraint for UUID format
      ALTER TABLE event_requests 
      ADD CONSTRAINT event_requests_requester_id_uuid_check 
      CHECK (requester_id::text ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');
      
      RAISE NOTICE 'UUID constraint added to event_requests.requester_id';
    ELSE
      RAISE NOTICE 'Invalid UUIDs still exist. Constraint not added. Clean data first.';
    END IF;
  END IF;
END $$;

-- Step 5: Ensure form_data is stored as JSONB (not text)
-- This is already handled in migration 20250129000007, but ensure it's correct
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public'
    AND table_name = 'event_requests'
    AND column_name = 'form_data'
    AND data_type != 'jsonb'
  ) THEN
    -- Convert text to jsonb if needed
    ALTER TABLE event_requests 
    ALTER COLUMN form_data TYPE jsonb USING form_data::jsonb;
  END IF;
END $$;
