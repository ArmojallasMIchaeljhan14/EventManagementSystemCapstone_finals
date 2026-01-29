-- ===================================================================
-- ADD FORM_DATA COLUMN TO EVENT_REQUESTS
-- Migration: 20250129000007_add_form_data_column.sql
-- ===================================================================

-- Add form_data column to store complete form submission data as JSON
ALTER TABLE event_requests ADD COLUMN IF NOT EXISTS form_data JSONB;

-- Add index for JSONB queries if needed
CREATE INDEX IF NOT EXISTS idx_event_requests_form_data ON event_requests USING GIN (form_data);
