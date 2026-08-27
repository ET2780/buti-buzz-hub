-- 1. messages: prevent sender spoofing
DROP POLICY IF EXISTS "Anyone can insert messages" ON public.messages;
DROP POLICY IF EXISTS "Allow anonymous users to insert messages" ON public.messages;
DROP POLICY IF EXISTS "Allow anonymous users to view messages" ON public.messages;
DROP POLICY IF EXISTS "All users can read messages" ON public.messages;

CREATE POLICY "Authenticated users can read messages"
  ON public.messages FOR SELECT TO authenticated USING (true);

CREATE POLICY "Users can insert their own messages"
  ON public.messages FOR INSERT TO authenticated WITH CHECK (auth.uid() = sender_id);

REVOKE ALL ON public.messages FROM anon;
GRANT SELECT, INSERT ON public.messages TO authenticated;
GRANT ALL ON public.messages TO service_role;

-- 2. profiles: remove blanket access
DROP POLICY IF EXISTS "Allow all actions for everyone" ON public.profiles;
DROP POLICY IF EXISTS "Allow anonymous users to insert profiles" ON public.profiles;
DROP POLICY IF EXISTS "Allow anonymous profile creation" ON public.profiles;
DROP POLICY IF EXISTS "Users can view their own profiles" ON public.profiles;

CREATE POLICY "Authenticated users can view profiles"
  ON public.profiles FOR SELECT TO authenticated USING (true);

CREATE POLICY "Users can insert their own profile"
  ON public.profiles FOR INSERT TO authenticated WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can update their own profile"
  ON public.profiles FOR UPDATE TO authenticated USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can delete their own profile"
  ON public.profiles FOR DELETE TO authenticated USING (auth.uid() = id);

REVOKE ALL ON public.profiles FROM anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.profiles TO authenticated;
GRANT ALL ON public.profiles TO service_role;

-- 3. is_admin now reads the protected user_roles table
CREATE OR REPLACE FUNCTION public.is_admin(user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles ur
    WHERE ur.user_id = is_admin.user_id AND ur.role = 'admin'
  );
$$;

-- 4. song_requests: no anonymous full read
DROP POLICY IF EXISTS "Enable read access for all users" ON public.song_requests;
DROP POLICY IF EXISTS "Enable all access for admins" ON public.song_requests;
DROP POLICY IF EXISTS "Enable delete for users based on user_id" ON public.song_requests;
DROP POLICY IF EXISTS "Enable insert for authenticated users only" ON public.song_requests;
DROP POLICY IF EXISTS "Enable update for users based on user_id" ON public.song_requests;
DROP POLICY IF EXISTS "Users can view their own song requests" ON public.song_requests;

CREATE POLICY "Users view own song requests"
  ON public.song_requests FOR SELECT TO authenticated
  USING (auth.uid() = user_id OR public.is_admin(auth.uid()));
CREATE POLICY "Users insert own song requests"
  ON public.song_requests FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users update own song requests"
  ON public.song_requests FOR UPDATE TO authenticated
  USING (auth.uid() = user_id OR public.is_admin(auth.uid()))
  WITH CHECK (auth.uid() = user_id OR public.is_admin(auth.uid()));
CREATE POLICY "Users delete own song requests"
  ON public.song_requests FOR DELETE TO authenticated
  USING (auth.uid() = user_id OR public.is_admin(auth.uid()));

REVOKE ALL ON public.song_requests FROM anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.song_requests TO authenticated;
GRANT ALL ON public.song_requests TO service_role;

-- 5. colors: enable RLS (public reference data, read-only)
ALTER TABLE public.colors ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Anyone can read colors" ON public.colors FOR SELECT USING (true);
GRANT SELECT ON public.colors TO anon, authenticated;
GRANT ALL ON public.colors TO service_role;

-- 6. Tables with RLS but no policies
CREATE POLICY "Authenticated users can read deals"
  ON public.deals FOR SELECT TO authenticated USING (true);
CREATE POLICY "Admins manage deals"
  ON public.deals FOR ALL TO authenticated
  USING (public.is_admin(auth.uid())) WITH CHECK (public.is_admin(auth.uid()));
GRANT SELECT ON public.deals TO authenticated;
GRANT ALL ON public.deals TO service_role;

CREATE POLICY "Users manage own song suggestions"
  ON public.song_suggestions FOR ALL TO authenticated
  USING (auth.uid() = user_id OR public.is_admin(auth.uid()))
  WITH CHECK (auth.uid() = user_id);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.song_suggestions TO authenticated;
GRANT ALL ON public.song_suggestions TO service_role;

CREATE POLICY "Admins can read system logs"
  ON public.system_logs FOR SELECT TO authenticated USING (public.is_admin(auth.uid()));
GRANT SELECT ON public.system_logs TO authenticated;
GRANT ALL ON public.system_logs TO service_role;

CREATE POLICY "Admins manage test table"
  ON public.test FOR ALL TO authenticated
  USING (public.is_admin(auth.uid())) WITH CHECK (public.is_admin(auth.uid()));
GRANT SELECT, INSERT, UPDATE, DELETE ON public.test TO authenticated;
GRANT ALL ON public.test TO service_role;

-- 7. Pin search_path on all remaining functions
ALTER FUNCTION public.approve_demo_song_request(uuid) SET search_path = public;
ALTER FUNCTION public.approve_song_request(uuid) SET search_path = public;
ALTER FUNCTION public.cleanup_old_data() SET search_path = public;
ALTER FUNCTION public.delete_expired_bulletin_posts() SET search_path = public;
ALTER FUNCTION public.get_recent_demo_song_requests() SET search_path = public;
ALTER FUNCTION public.get_recent_song_requests(integer) SET search_path = public;
ALTER FUNCTION public.get_user_profile(uuid) SET search_path = public;
ALTER FUNCTION public.handle_updated_at() SET search_path = public;
ALTER FUNCTION public.handle_updated_at_example() SET search_path = public;
ALTER FUNCTION public.has_role(user_role) SET search_path = public;
ALTER FUNCTION public.is_authenticated() SET search_path = public;
ALTER FUNCTION public.nightly_cleanup() SET search_path = public;
ALTER FUNCTION public.reject_demo_song_request(uuid) SET search_path = public;
ALTER FUNCTION public.reject_song_request(uuid) SET search_path = public;