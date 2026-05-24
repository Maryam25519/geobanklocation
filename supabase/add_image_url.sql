-- ============================================
-- Add image_url column to branches table
-- + Create Supabase Storage bucket for branch images
-- Run this in Supabase Dashboard > SQL Editor
-- ============================================

-- 1. Add image_url column to branches table
ALTER TABLE branches
ADD COLUMN IF NOT EXISTS image_url TEXT;

COMMENT ON COLUMN branches.image_url IS 'Public URL of branch image stored in Supabase Storage (nullable)';

-- 2. Create a storage bucket for branch images
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
    'branch-images',
    'branch-images',
    TRUE,
    5242880,  -- 5MB max file size
    ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/gif']
)
ON CONFLICT (id) DO UPDATE SET
    allowed_mime_types = ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/gif'],
    file_size_limit = 5242880;

-- 3. Drop existing policies if they exist, then recreate
DROP POLICY IF EXISTS "Public read branch images" ON storage.objects;
DROP POLICY IF EXISTS "Allow upload branch images" ON storage.objects;
DROP POLICY IF EXISTS "Allow update branch images" ON storage.objects;
DROP POLICY IF EXISTS "Allow delete branch images" ON storage.objects;

CREATE POLICY "Public read branch images"
ON storage.objects FOR SELECT
USING (bucket_id = 'branch-images');

CREATE POLICY "Allow upload branch images"
ON storage.objects FOR INSERT
WITH CHECK (bucket_id = 'branch-images');

CREATE POLICY "Allow update branch images"
ON storage.objects FOR UPDATE
USING (bucket_id = 'branch-images')
WITH CHECK (bucket_id = 'branch-images');

CREATE POLICY "Allow delete branch images"
ON storage.objects FOR DELETE
USING (bucket_id = 'branch-images');
