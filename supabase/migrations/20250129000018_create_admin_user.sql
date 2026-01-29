-- ===================================================================
-- CREATE ADMIN USER
-- Migration: 20250129000018_create_admin_user.sql
-- ===================================================================
-- This creates an admin user directly in the database
-- Replace the email and password hash with your desired credentials

-- Generate a UUID for the admin user
DO $$
DECLARE
  admin_id UUID := gen_random_uuid();
  admin_email TEXT := 'admin@example.com'; -- CHANGE THIS
  admin_password_hash TEXT := '$2a$10$YourHashedPasswordHere'; -- CHANGE THIS - use bcrypt hash
  admin_name TEXT := 'Admin User'; -- CHANGE THIS
BEGIN
  -- First, create entry in auth.users (if using Supabase Auth)
  -- If not using Supabase Auth, you can skip this and just create in public.users
  
  -- Create in public.users with generated UUID
  INSERT INTO public.users (
    id,
    name,
    email,
    password,
    role,
    is_active,
    email_verified,
    created_at,
    updated_at
  ) VALUES (
    admin_id,
    admin_name,
    admin_email,
    admin_password_hash,
    'admin',
    TRUE,
    TRUE,
    NOW(),
    NOW()
  )
  ON CONFLICT (id) DO UPDATE SET
    role = 'admin',
    is_active = TRUE,
    updated_at = NOW();
    
  RAISE NOTICE 'Admin user created with ID: %', admin_id;
END $$;

-- ===================================================================
-- ALTERNATIVE: Simple insert (if you want to specify UUID manually)
-- ===================================================================
-- Uncomment and modify the following if you want to use a specific UUID:

/*
INSERT INTO public.users (
  id,
  name,
  email,
  password,
  role,
  is_active,
  email_verified
) VALUES (
  'YOUR-UUID-HERE'::uuid,  -- Replace with your desired UUID
  'Admin User',
  'admin@example.com',     -- Replace with your email
  '$2a$10$YourHashedPasswordHere', -- Replace with bcrypt hash of your password
  'admin',
  TRUE,
  TRUE
)
ON CONFLICT (id) DO UPDATE SET
  role = 'admin',
  is_active = TRUE;
*/
