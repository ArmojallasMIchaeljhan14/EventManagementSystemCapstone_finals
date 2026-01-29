-- ===================================================================
-- MULTIMEDIA SYSTEM - Posts, Comments, Likes
-- Migration: 20250129000003_multimedia_system.sql
-- ===================================================================

-- Create multimedia posts table
CREATE TABLE IF NOT EXISTS multimedia_posts (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  user_name VARCHAR(255) NOT NULL,
  user_role VARCHAR(50) NOT NULL DEFAULT 'organizer',
  title TEXT,
  content TEXT NOT NULL,
  media_type VARCHAR(50) CHECK (media_type IN ('image', 'video', 'text', 'meme')),
  media_url TEXT,
  tags TEXT[],
  likes_count INTEGER DEFAULT 0,
  comments_count INTEGER DEFAULT 0,
  is_active BOOLEAN DEFAULT TRUE,
  is_approved BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL
);

-- Create multimedia comments table
CREATE TABLE IF NOT EXISTS multimedia_comments (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  post_id UUID NOT NULL REFERENCES multimedia_posts(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  user_name VARCHAR(255) NOT NULL,
  comment_text TEXT NOT NULL,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL
);

-- Create multimedia likes table
CREATE TABLE IF NOT EXISTS multimedia_likes (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  post_id UUID NOT NULL REFERENCES multimedia_posts(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL,
  UNIQUE(post_id, user_id)
);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_multimedia_posts_user ON multimedia_posts(user_id);
CREATE INDEX IF NOT EXISTS idx_multimedia_posts_active ON multimedia_posts(is_active);
CREATE INDEX IF NOT EXISTS idx_multimedia_posts_approved ON multimedia_posts(is_approved);
CREATE INDEX IF NOT EXISTS idx_multimedia_comments_post ON multimedia_comments(post_id);
CREATE INDEX IF NOT EXISTS idx_multimedia_likes_post ON multimedia_likes(post_id);

-- Enable RLS (permissive for now - adjust as needed)
ALTER TABLE multimedia_posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE multimedia_comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE multimedia_likes ENABLE ROW LEVEL SECURITY;

-- Create permissive policies (adjust based on your security requirements)
DROP POLICY IF EXISTS "Public read access" ON multimedia_posts;
CREATE POLICY "Public read access" ON multimedia_posts FOR SELECT USING (is_active = true AND is_approved = true);

DROP POLICY IF EXISTS "Authenticated users can create posts" ON multimedia_posts;
CREATE POLICY "Authenticated users can create posts" ON multimedia_posts FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Users can update own posts" ON multimedia_posts;
CREATE POLICY "Users can update own posts" ON multimedia_posts FOR UPDATE USING (user_id = auth.uid());

DROP POLICY IF EXISTS "Users can delete own posts" ON multimedia_posts;
CREATE POLICY "Users can delete own posts" ON multimedia_posts FOR DELETE USING (user_id = auth.uid());

DROP POLICY IF EXISTS "Public read comments" ON multimedia_comments;
CREATE POLICY "Public read comments" ON multimedia_comments FOR SELECT USING (is_active = true);

DROP POLICY IF EXISTS "Authenticated users can comment" ON multimedia_comments;
CREATE POLICY "Authenticated users can comment" ON multimedia_comments FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Public read likes" ON multimedia_likes;
CREATE POLICY "Public read likes" ON multimedia_likes FOR SELECT USING (true);

DROP POLICY IF EXISTS "Authenticated users can like" ON multimedia_likes;
CREATE POLICY "Authenticated users can like" ON multimedia_likes FOR ALL USING (auth.uid() IS NOT NULL);
