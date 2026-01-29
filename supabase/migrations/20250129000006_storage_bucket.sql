-- ===================================================================
-- STORAGE BUCKET SETUP
-- Migration: 20250129000006_storage_bucket.sql
-- ===================================================================

-- Create venue-images storage bucket
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'venue-images',
  'venue-images',
  true,
  10485760, -- 10MB limit
  ARRAY['image/jpeg', 'image/png', 'image/gif', 'image/webp']::text[]
)
ON CONFLICT (id) DO NOTHING;

-- Enable RLS on storage.objects (if not already enabled)
ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;

-- Create RLS policies for the venue-images bucket
DROP POLICY IF EXISTS "Public Access for venue images" ON storage.objects;
CREATE POLICY "Public Access for venue images" ON storage.objects
  FOR SELECT USING (bucket_id = 'venue-images');

DROP POLICY IF EXISTS "Authenticated users can upload venue images" ON storage.objects;
CREATE POLICY "Authenticated users can upload venue images" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id = 'venue-images' 
    AND auth.uid() IS NOT NULL
  );

DROP POLICY IF EXISTS "Users can update their own venue images" ON storage.objects;
CREATE POLICY "Users can update their own venue images" ON storage.objects
  FOR UPDATE USING (
    bucket_id = 'venue-images' 
    AND auth.uid() IS NOT NULL
  );

DROP POLICY IF EXISTS "Users can delete their own venue images" ON storage.objects;
CREATE POLICY "Users can delete their own venue images" ON storage.objects
  FOR DELETE USING (
    bucket_id = 'venue-images' 
    AND auth.uid() IS NOT NULL
  );
