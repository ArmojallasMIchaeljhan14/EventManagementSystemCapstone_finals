-- ===================================================================
-- CONVERT USERS TABLE TO INTEGER ID (if currently UUID)
-- Migration: 20250129000011_convert_users_to_integer_id.sql
-- ===================================================================
-- This migration handles the case where users table should use integer IDs
-- instead of UUIDs

-- Step 1: Check current users table id type and convert if needed
DO $$
DECLARE
  users_id_type TEXT;
  current_id_type TEXT;
BEGIN
  IF EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'users') THEN
    SELECT data_type INTO users_id_type
    FROM information_schema.columns
    WHERE table_schema = 'public'
    AND table_name = 'users'
    AND column_name = 'id';
    
    RAISE NOTICE 'Current users.id type: %', users_id_type;
    
    -- If id is UUID but should be integer, we need to convert
    -- Note: This requires careful handling of foreign key references
    IF users_id_type = 'uuid' THEN
      RAISE NOTICE 'Users table has UUID id. Conversion to integer requires:';
      RAISE NOTICE '1. Dropping foreign key constraints';
      RAISE NOTICE '2. Converting UUID to integer (requires mapping)';
      RAISE NOTICE '3. Updating all referencing tables';
      RAISE NOTICE '4. Recreating constraints';
      RAISE NOTICE 'This is a complex operation - manual intervention recommended.';
    ELSIF users_id_type IN ('integer', 'bigint', 'smallint') THEN
      RAISE NOTICE 'Users table already uses integer id. No conversion needed.';
    ELSE
      RAISE NOTICE 'Users table id type is: %. Expected integer or UUID.', users_id_type;
    END IF;
  END IF;
END $$;

-- Step 2: Update event_requests to accept integer requester_id
-- Remove UUID constraint if it exists
ALTER TABLE event_requests DROP CONSTRAINT IF EXISTS event_requests_requester_id_uuid_check;

-- Step 3: Ensure requester_id can be integer (if users.id is integer)
-- Change the foreign key constraint to match users table id type
DO $$
DECLARE
  users_id_type TEXT;
  requester_id_type TEXT;
BEGIN
  IF EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'users') THEN
    SELECT data_type INTO users_id_type
    FROM information_schema.columns
    WHERE table_schema = 'public'
    AND table_name = 'users'
    AND column_name = 'id';
    
    SELECT data_type INTO requester_id_type
    FROM information_schema.columns
    WHERE table_schema = 'public'
    AND table_name = 'event_requests'
    AND column_name = 'requester_id';
    
    -- If users.id is integer but requester_id is UUID, we need to convert
    IF users_id_type IN ('integer', 'bigint', 'smallint') AND requester_id_type = 'uuid' THEN
      RAISE NOTICE 'Converting event_requests.requester_id from UUID to integer...';
      
      -- Drop RLS policies first (they depend on the column)
      DROP POLICY IF EXISTS "Users manage own requests" ON event_requests;
      DROP POLICY IF EXISTS "Admins can view all requests" ON event_requests;
      
      -- Drop foreign key constraint
      ALTER TABLE event_requests DROP CONSTRAINT IF EXISTS event_requests_requester_id_fkey;
      
      -- Drop UUID constraint if exists
      ALTER TABLE event_requests DROP CONSTRAINT IF EXISTS event_requests_requester_id_uuid_check;
      
      -- Clean invalid data (non-integer UUIDs)
      DELETE FROM event_requests 
      WHERE requester_id::text !~ '^[0-9]+$';
      
      -- Convert the column type
      ALTER TABLE event_requests 
      ALTER COLUMN requester_id TYPE INTEGER USING requester_id::text::integer;
      
      -- Recreate foreign key constraint
      ALTER TABLE event_requests
      ADD CONSTRAINT event_requests_requester_id_fkey 
      FOREIGN KEY (requester_id) REFERENCES public.users(id) ON DELETE CASCADE;
      
      -- Recreate RLS policies (for integer IDs)
      -- Note: This assumes users table has integer IDs and doesn't reference auth.users
      CREATE POLICY "Users manage own requests" ON event_requests
        FOR ALL USING (
          requester_id IN (
            SELECT id FROM public.users 
            WHERE id::text = (SELECT current_setting('request.jwt.claims', true)::json->>'user_id')::text
            OR id::text = (SELECT current_setting('request.jwt.claims', true)::json->>'sub')::text
          )
        );
      
      CREATE POLICY "Admins can view all requests" ON event_requests
        FOR SELECT USING (
          EXISTS (
            SELECT 1 FROM public.users 
            WHERE role = 'admin'
          )
        );
      
      RAISE NOTICE 'Successfully converted requester_id to integer.';
    ELSIF users_id_type IN ('integer', 'bigint', 'smallint') AND requester_id_type IN ('integer', 'bigint', 'smallint') THEN
      RAISE NOTICE 'event_requests.requester_id already matches users.id type (integer).';
    ELSE
      RAISE NOTICE 'No conversion needed. users.id: %, requester_id: %', users_id_type, requester_id_type;
    END IF;
  END IF;
END $$;
