-- ============================================================================
-- Supabase Row Level Security (RLS) Policies & Secure RPCs for SmartHelp
-- ============================================================================
-- Instructions:
-- 1. Open your Supabase Dashboard: https://supabase.com/dashboard
-- 2. Go to the "SQL Editor" tab from the left sidebar.
-- 3. Copy and paste the entire contents of this file, then click "Run".
-- ============================================================================

-- ============================================================================
-- Step 0: Non-destructive Schema Migration (Preserves Existing Data)
-- ============================================================================

-- 1. Safely add address column to profiles and help_requests if not already present
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS address text;
ALTER TABLE public.help_requests ADD COLUMN IF NOT EXISTS address text;

-- 2. Drop any legacy static CHECK constraints that prevent existing users from
-- updating their profiles when phone/address were previously null.
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS check_profiles_phone_non_empty;
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS check_profiles_senior_address;
ALTER TABLE public.help_requests DROP CONSTRAINT IF EXISTS check_help_requests_address;
ALTER TABLE public.help_requests DROP CONSTRAINT IF EXISTS check_help_requests_phone;

-- 3. Grant schema and sequence usage to authenticated users
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated;


-- ============================================================================
-- 1. Helper Security Functions (Avoids Circular RLS Recursion)
-- ============================================================================

-- Function: get_current_user_role()
-- Returns the role ('senior' or 'volunteer') of the authenticated caller.
-- Marked SECURITY DEFINER so querying public.profiles does NOT trigger RLS recursion.
-- SET search_path = '' prevents search-path hijacking.
CREATE OR REPLACE FUNCTION public.get_current_user_role()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT role FROM public.profiles WHERE id = auth.uid();
$$;

-- Revoke public execution; allow only authenticated callers
REVOKE EXECUTE ON FUNCTION public.get_current_user_role() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_current_user_role() TO authenticated;


-- Function: can_view_profile(target_profile_id uuid)
-- Checks whether caller is permitted to read target_profile_id.
-- Marked SECURITY DEFINER so inspecting public.help_requests does NOT trigger RLS recursion.
-- Permissions:
--   1. Caller can always read their own profile.
--   2. Senior can read their assigned volunteer's contact info (accepted/completed).
--   3. Volunteer can read the senior's contact info ONLY after accepting the request.
CREATE OR REPLACE FUNCTION public.can_view_profile(target_profile_id uuid)
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
BEGIN
  IF v_caller_id IS NULL THEN
    RETURN false;
  END IF;

  -- 1. Own profile
  IF v_caller_id = target_profile_id THEN
    RETURN true;
  END IF;

  -- 2. Senior viewing the volunteer assigned to their accepted/completed request
  IF EXISTS (
    SELECT 1 FROM public.help_requests
    WHERE senior_id = v_caller_id::text
      AND volunteer_id = target_profile_id::text
      AND status IN ('accepted', 'completed')
  ) THEN
    RETURN true;
  END IF;

  -- 3. Volunteer viewing the senior whose request they accepted/completed
  IF EXISTS (
    SELECT 1 FROM public.help_requests
    WHERE volunteer_id = v_caller_id::text
      AND senior_id = target_profile_id::text
      AND status IN ('accepted', 'completed')
  ) THEN
    RETURN true;
  END IF;

  RETURN false;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.can_view_profile(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_view_profile(uuid) TO authenticated;


-- ============================================================================
-- 2. Table: public.profiles
-- Schema:
--   - id (UUID, PK, references auth.users)
--   - email (TEXT)
--   - full_name (TEXT)
--   - role (TEXT: 'senior' or 'volunteer')
--   - phone (TEXT)
--   - address (TEXT)
--   - created_at (TIMESTAMPTZ)
-- ============================================================================

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- Grant table privileges to authenticated users (RLS policies govern row-level access)
GRANT SELECT, INSERT, UPDATE ON TABLE public.profiles TO authenticated;

-- Comprehensive cleanup of all existing policies on profiles
DO $$
DECLARE
  r RECORD;
BEGIN
  FOR r IN (
    SELECT policyname
    FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'profiles'
  ) LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.profiles;', r.policyname);
  END LOOP;
END $$;

-- Policy 1: SELECT
-- Uses SECURITY DEFINER helper to prevent infinite recursion and protect contact info
CREATE POLICY "Restrict profile visibility"
ON public.profiles
FOR SELECT
TO authenticated
USING (public.can_view_profile(id));

-- Policy 2: INSERT
CREATE POLICY "Users can insert their own profile"
ON public.profiles
FOR INSERT
TO authenticated
WITH CHECK (
  auth.uid() = id
  AND role IN ('senior', 'volunteer')
);

-- Policy 3: UPDATE
-- Users cannot modify their role column via client update
CREATE POLICY "Users can update own profile excluding role"
ON public.profiles
FOR UPDATE
TO authenticated
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- Trigger Function: Smart Profile Validation
-- Enforces mandatory fields for new signups while safely allowing existing legacy users
-- with missing details to update their profiles without unrelated updates failing.
CREATE OR REPLACE FUNCTION public.validate_profile_requirements()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  -- 1. On INSERT (new signups): strictly require phone for all and address for seniors
  IF TG_OP = 'INSERT' THEN
    IF NEW.phone IS NULL OR length(trim(NEW.phone)) < 5 THEN
      RAISE EXCEPTION 'Phone number is required for registration (minimum 5 digits)';
    END IF;

    IF NEW.role = 'senior' AND (NEW.address IS NULL OR length(trim(NEW.address)) = 0) THEN
      RAISE EXCEPTION 'Address is required for senior citizen registration';
    END IF;
  END IF;

  -- 2. On UPDATE:
  IF TG_OP = 'UPDATE' THEN
    -- Strictly forbid role changes at database level
    IF OLD.role IS DISTINCT FROM NEW.role THEN
      RAISE EXCEPTION 'Changing user role is strictly forbidden';
    END IF;

    -- If a phone number is being provided or updated, validate format
    IF NEW.phone IS NOT NULL AND length(trim(NEW.phone)) < 5 THEN
      RAISE EXCEPTION 'Phone number must be at least 5 digits';
    END IF;

    -- If phone was previously present and valid, do not allow wiping it to empty
    IF OLD.phone IS NOT NULL AND length(trim(OLD.phone)) >= 5 THEN
      IF NEW.phone IS NULL OR length(trim(NEW.phone)) < 5 THEN
        RAISE EXCEPTION 'Phone number cannot be removed once provided';
      END IF;
    END IF;

    -- Address validation for seniors
    IF OLD.role = 'senior' THEN
      IF NEW.address IS NOT NULL AND length(trim(NEW.address)) = 0 THEN
        RAISE EXCEPTION 'Address cannot be empty';
      END IF;

      IF OLD.address IS NOT NULL AND length(trim(OLD.address)) > 0
         AND NEW.address IS NULL THEN
        RAISE EXCEPTION 'Senior address cannot be removed once provided';
      END IF;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.validate_profile_requirements() FROM PUBLIC, anon;

-- Clean up any old trigger
DROP TRIGGER IF EXISTS trg_prevent_profile_role_change ON public.profiles;
DROP TRIGGER IF EXISTS trg_validate_profile_requirements ON public.profiles;

CREATE TRIGGER trg_validate_profile_requirements
  BEFORE INSERT OR UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_profile_requirements();


-- ============================================================================
-- 3. Table: public.help_requests
-- Schema:
--   - id (UUID, PK, default pg_catalog.gen_random_uuid())
--   - senior_id (TEXT)
--   - senior_name (TEXT)
--   - senior_phone (TEXT)
--   - address (TEXT)
--   - category (TEXT)
--   - urgency (TEXT)
--   - description (TEXT)
--   - status (TEXT, default 'pending')
--   - volunteer_id (TEXT)
--   - volunteer_name (TEXT)
--   - created_at (TIMESTAMPTZ)
--   - updated_at (TIMESTAMPTZ)
-- ============================================================================

ALTER TABLE public.help_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.help_requests ALTER COLUMN id SET DEFAULT pg_catalog.gen_random_uuid();

-- Grant table privileges to authenticated users (RLS policies govern row-level access)
-- NOTE: Only SELECT and INSERT are granted directly. Direct UPDATE and DELETE are NOT granted,
-- ensuring all updates (accepting, completing, cancelling) MUST execute through secure RPCs.
GRANT SELECT, INSERT ON TABLE public.help_requests TO authenticated;

-- Comprehensive cleanup of ALL existing policies on help_requests
DO $$
DECLARE
  r RECORD;
BEGIN
  FOR r IN (
    SELECT policyname
    FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'help_requests'
  ) LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.help_requests;', r.policyname);
  END LOOP;
END $$;

-- Policy 1: SELECT
-- Contact Privacy Enforcement:
-- - Seniors see their own requests (including phone and address).
-- - Volunteers CANNOT directly select pending requests from this table (they must use the secure
--   get_available_help_requests() RPC which redacts phone and address).
-- - Volunteers can ONLY select rows where they are the assigned volunteer (accepted or completed).
CREATE POLICY "View authorized help requests"
ON public.help_requests
FOR SELECT
TO authenticated
USING (
  senior_id = auth.uid()::text
  OR (
    volunteer_id = auth.uid()::text
    AND status IN ('accepted', 'completed')
  )
);

-- Policy 2: INSERT
-- Only seniors can create help requests; senior_id must match auth.uid().
CREATE POLICY "Seniors can insert their own requests"
ON public.help_requests
FOR INSERT
TO authenticated
WITH CHECK (
  senior_id = auth.uid()::text
  AND public.get_current_user_role() = 'senior'
);

-- Direct UPDATE and DELETE policies are INTENTIONALLY OMITTED.
-- All state changes (accepting, completing, cancelling) MUST execute through secure RPCs.


-- Trigger Function: Secure Help Request Creation
-- Never trusts client-supplied senior_name or senior_phone. Automatically populates
-- senior_id, senior_name, and senior_phone from the authenticated caller's profile.
-- Ensures the request address is non-empty while keeping it request-specific.
CREATE OR REPLACE FUNCTION public.populate_help_request_senior_info()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_caller_role text;
  v_senior_name text;
  v_senior_phone text;
BEGIN
  -- 1. Check authentication
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  -- 2. Verify caller role and retrieve verified profile info
  SELECT p.role, p.full_name, p.phone
  INTO v_caller_role, v_senior_name, v_senior_phone
  FROM public.profiles p
  WHERE p.id = v_caller_id;

  IF v_caller_role IS NULL OR v_caller_role != 'senior' THEN
    RAISE EXCEPTION 'Only registered senior citizens can create help requests';
  END IF;

  IF v_senior_phone IS NULL OR length(trim(v_senior_phone)) < 5 THEN
    RAISE EXCEPTION 'You must have a verified phone number in your profile before creating a request';
  END IF;

  -- 3. Validate request-specific address
  IF NEW.address IS NULL OR length(trim(NEW.address)) = 0 THEN
    RAISE EXCEPTION 'A valid assistance address is required for this request';
  END IF;

  -- 4. Overwrite any client-supplied identity fields with trusted database values
  NEW.senior_id := v_caller_id::text;
  NEW.senior_name := COALESCE(NULLIF(trim(v_senior_name), ''), 'Senior Citizen');
  NEW.senior_phone := v_senior_phone;
  NEW.status := 'pending';
  NEW.volunteer_id := NULL;
  NEW.volunteer_name := NULL;
  NEW.created_at := COALESCE(NEW.created_at, pg_catalog.now());

  RETURN NEW;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.populate_help_request_senior_info() FROM PUBLIC, anon;

DROP TRIGGER IF EXISTS trg_populate_help_request_senior_info ON public.help_requests;
CREATE TRIGGER trg_populate_help_request_senior_info
  BEFORE INSERT ON public.help_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.populate_help_request_senior_info();


-- ============================================================================
-- 4. Secure Database RPC Functions
-- ============================================================================

-- RPC 0: Get Available Help Requests (Volunteers)
-- Database-level Contact Privacy Enforcement:
-- - Returns all pending requests for volunteers.
-- - Strictly masks senior_phone and address as NULL so volunteers cannot view contact info
--   prior to accepting the task.
DROP FUNCTION IF EXISTS public.get_available_help_requests();
CREATE OR REPLACE FUNCTION public.get_available_help_requests()
RETURNS TABLE (
  id uuid,
  senior_id text,
  senior_name text,
  senior_phone text,
  address text,
  category text,
  urgency text,
  description text,
  status text,
  volunteer_id text,
  volunteer_name text,
  created_at timestamptz,
  updated_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_caller_role text;
BEGIN
  -- 1. Check authentication
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  -- 2. Verify caller role is volunteer (fully qualify profile column with alias p to prevent ambiguity)
  SELECT p.role INTO v_caller_role
  FROM public.profiles AS p
  WHERE p.id = v_caller_id;

  IF v_caller_role IS NULL OR v_caller_role != 'volunteer' THEN
    RAISE EXCEPTION 'Only volunteers can view available help requests';
  END IF;

  -- 3. Return pending requests with contact phone and address masked
  RETURN QUERY
  SELECT
    hr.id,
    hr.senior_id,
    hr.senior_name,
    NULL::text AS senior_phone,
    NULL::text AS address,
    hr.category,
    hr.urgency,
    hr.description,
    hr.status,
    hr.volunteer_id,
    hr.volunteer_name,
    hr.created_at,
    hr.updated_at
  FROM public.help_requests AS hr
  WHERE hr.status = 'pending'
  ORDER BY hr.created_at DESC;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.get_available_help_requests() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_available_help_requests() TO authenticated;


-- RPC 1: Accept Help Request (Volunteer)
-- - Atomic with row-level locking (FOR UPDATE) to prevent race conditions.
-- - Verifies caller has volunteer role on the database side.
-- - Sets volunteer_id and pulls verified volunteer name from public.profiles.
CREATE OR REPLACE FUNCTION public.accept_help_request(p_request_id uuid)
RETURNS public.help_requests
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_caller_role text;
  v_caller_name text;
  v_updated_row public.help_requests;
BEGIN
  -- 1. Check authentication
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  -- 2. Verify caller role is volunteer
  SELECT p.role, p.full_name INTO v_caller_role, v_caller_name
  FROM public.profiles p
  WHERE p.id = v_caller_id;

  IF v_caller_role IS NULL OR v_caller_role != 'volunteer' THEN
    RAISE EXCEPTION 'Only registered volunteers can accept help requests';
  END IF;

  -- 3. Lock row and verify it is still pending & unassigned
  PERFORM 1
  FROM public.help_requests hr
  WHERE hr.id = p_request_id
    AND hr.status = 'pending'
    AND hr.volunteer_id IS NULL
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request is no longer pending or has already been accepted by another volunteer';
  END IF;

  -- 4. Atomically update request to accepted
  UPDATE public.help_requests AS hr
  SET
    status = 'accepted',
    volunteer_id = v_caller_id::text,
    volunteer_name = COALESCE(v_caller_name, 'Volunteer'),
    updated_at = pg_catalog.now()
  WHERE hr.id = p_request_id
  RETURNING hr.* INTO v_updated_row;

  RETURN v_updated_row;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.accept_help_request(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.accept_help_request(uuid) TO authenticated;


-- RPC 2: Complete Help Request (Senior Citizen)
-- - Called by the senior citizen when the volunteer finishes the task.
-- - Verifies caller is the senior who created the request.
-- - Verifies the task is in 'accepted' status.
-- - Transitions status to 'completed', which automatically updates in volunteer's history.
CREATE OR REPLACE FUNCTION public.complete_help_request(p_request_id uuid)
RETURNS public.help_requests
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_updated_row public.help_requests;
BEGIN
  -- 1. Check authentication
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  -- 2. Lock row and verify caller is the senior who created the request and status is accepted
  PERFORM 1
  FROM public.help_requests hr
  WHERE hr.id = p_request_id
    AND hr.senior_id = v_caller_id::text
    AND hr.status = 'accepted'
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request not found, not created by you, or not in accepted status';
  END IF;

  -- 3. Update task to completed
  UPDATE public.help_requests AS hr
  SET
    status = 'completed',
    updated_at = pg_catalog.now()
  WHERE hr.id = p_request_id
  RETURNING hr.* INTO v_updated_row;

  RETURN v_updated_row;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.complete_help_request(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.complete_help_request(uuid) TO authenticated;


-- RPC 3: Cancel Help Request (Senior Citizen)
-- - Verifies caller is authenticated.
-- - Verifies caller is the senior who created the request.
-- - Allows cancellation as long as the task has not already been completed or cancelled.
CREATE OR REPLACE FUNCTION public.cancel_help_request(p_request_id uuid)
RETURNS public.help_requests
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_updated_row public.help_requests;
BEGIN
  -- 1. Check authentication
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  -- 2. Lock row and verify caller is the owner and request is cancellable
  PERFORM 1
  FROM public.help_requests hr
  WHERE hr.id = p_request_id
    AND hr.senior_id = v_caller_id::text
    AND hr.status NOT IN ('completed', 'cancelled')
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request not found, not created by you, or already completed/cancelled';
  END IF;

  -- 3. Update status to cancelled
  UPDATE public.help_requests AS hr
  SET
    status = 'cancelled',
    updated_at = pg_catalog.now()
  WHERE hr.id = p_request_id
  RETURNING hr.* INTO v_updated_row;

  RETURN v_updated_row;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.cancel_help_request(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.cancel_help_request(uuid) TO authenticated;


-- ============================================================================
-- 5. Trigger: Auto-Create Profile on Signup
-- Captures phone and address into public.profiles
-- ============================================================================

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  INSERT INTO public.profiles (id, email, full_name, role, phone, address, created_at)
  VALUES (
    new.id,
    new.email,
    COALESCE(new.raw_user_meta_data->>'full_name', ''),
    COALESCE(new.raw_user_meta_data->>'role', 'senior'),
    new.raw_user_meta_data->>'phone',
    new.raw_user_meta_data->>'address',
    pg_catalog.now()
  )
  ON CONFLICT (id) DO UPDATE SET
    email = EXCLUDED.email,
    full_name = EXCLUDED.full_name,
    phone = COALESCE(EXCLUDED.phone, public.profiles.phone),
    address = COALESCE(EXCLUDED.address, public.profiles.address);
  RETURN new;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.handle_new_user() FROM PUBLIC, anon;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
