-- ===================================================================
-- FIX EVENT_REQUESTS COLUMN NAMES
-- Migration: 20250129000013_fix_event_requests_columns.sql
-- ===================================================================
-- Remove old column names and ensure correct schema

-- Step 1: Check if event_title column exists and migrate data to title
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public'
    AND table_name = 'event_requests'
    AND column_name = 'event_title'
  ) THEN
    -- Copy data from event_title to title if title is null
    UPDATE event_requests
    SET title = event_title
    WHERE title IS NULL AND event_title IS NOT NULL;
    
    -- Drop the old event_title column
    ALTER TABLE event_requests DROP COLUMN IF EXISTS event_title;
    
    RAISE NOTICE 'Removed event_title column, data migrated to title';
  END IF;
END $$;

-- Step 2: Remove other old column names that don't match schema
ALTER TABLE event_requests DROP COLUMN IF EXISTS user_id;
ALTER TABLE event_requests DROP COLUMN IF EXISTS start_date;
ALTER TABLE event_requests DROP COLUMN IF EXISTS end_date;
ALTER TABLE event_requests DROP COLUMN IF EXISTS budget;
ALTER TABLE event_requests DROP COLUMN IF EXISTS objectives;
ALTER TABLE event_requests DROP COLUMN IF EXISTS target_audience;
ALTER TABLE event_requests DROP COLUMN IF EXISTS committees;

-- Step 3: Ensure required columns exist with correct names
DO $$
BEGIN
  -- Ensure title exists and is NOT NULL
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public'
    AND table_name = 'event_requests'
    AND column_name = 'title'
  ) THEN
    ALTER TABLE event_requests ADD COLUMN title VARCHAR(255);
  END IF;
  
  -- Make title NOT NULL if it's not already
  ALTER TABLE event_requests ALTER COLUMN title SET NOT NULL;
  
  -- Ensure requester_id exists (should already exist)
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public'
    AND table_name = 'event_requests'
    AND column_name = 'requester_id'
  ) THEN
    ALTER TABLE event_requests ADD COLUMN requester_id INTEGER REFERENCES public.users(id) ON DELETE CASCADE;
  END IF;
  
  -- Ensure date exists
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public'
    AND table_name = 'event_requests'
    AND column_name = 'date'
  ) THEN
    ALTER TABLE event_requests ADD COLUMN date DATE;
  END IF;
  
  -- Ensure time exists
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public'
    AND table_name = 'event_requests'
    AND column_name = 'time'
  ) THEN
    ALTER TABLE event_requests ADD COLUMN time TIME;
  END IF;
  
  -- Ensure request_reason exists
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public'
    AND table_name = 'event_requests'
    AND column_name = 'request_reason'
  ) THEN
    ALTER TABLE event_requests ADD COLUMN request_reason TEXT;
  END IF;
END $$;
