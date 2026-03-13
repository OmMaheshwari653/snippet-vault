-- ═══════════════════════════════════════════════════════════════════
-- SnippetVault — Supabase Database Schema + RLS + Seed Data
-- Run this in the Supabase SQL Editor
-- ═══════════════════════════════════════════════════════════════════

-- ─── 1. Tables ───────────────────────────────────────────────────

-- Profiles (extends auth.users)
CREATE TABLE IF NOT EXISTS profiles (
  id         uuid PRIMARY KEY REFERENCES auth.users ON DELETE CASCADE,
  username   text UNIQUE NOT NULL,
  display_name text NOT NULL,
  avatar_url text,
  created_at timestamptz DEFAULT now()
);

-- Snippets
CREATE TABLE IF NOT EXISTS snippets (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  title      text NOT NULL,
  language   text NOT NULL,
  description text,
  code       text NOT NULL,
  is_public  boolean DEFAULT false,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Tags
CREATE TABLE IF NOT EXISTS tags (
  id   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text UNIQUE NOT NULL
);

-- Snippet ↔ Tag join table
CREATE TABLE IF NOT EXISTS snippet_tags (
  snippet_id uuid NOT NULL REFERENCES snippets(id) ON DELETE CASCADE,
  tag_id     uuid NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
  PRIMARY KEY (snippet_id, tag_id)
);

-- Snippet shares
CREATE TABLE IF NOT EXISTS snippet_shares (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  snippet_id  uuid NOT NULL REFERENCES snippets(id) ON DELETE CASCADE,
  shared_with uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  created_at  timestamptz DEFAULT now(),
  UNIQUE(snippet_id, shared_with)
);

-- ─── 2. Helper functions (SECURITY DEFINER = bypass RLS, breaks recursion) ──

-- Check if a snippet is shared with a given user (bypasses RLS on snippet_shares)
CREATE OR REPLACE FUNCTION is_snippet_shared_with(snippet_uuid uuid, user_uuid uuid)
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM snippet_shares
    WHERE snippet_id = snippet_uuid AND shared_with = user_uuid
  );
$$;

-- Check if a user owns a snippet (bypasses RLS on snippets)
CREATE OR REPLACE FUNCTION is_snippet_owner(snippet_uuid uuid, user_uuid uuid)
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM snippets
    WHERE id = snippet_uuid AND user_id = user_uuid
  );
$$;

-- ─── 3. RLS Policies ────────────────────────────────────────────

ALTER TABLE profiles       ENABLE ROW LEVEL SECURITY;
ALTER TABLE snippets       ENABLE ROW LEVEL SECURITY;
ALTER TABLE tags           ENABLE ROW LEVEL SECURITY;
ALTER TABLE snippet_tags   ENABLE ROW LEVEL SECURITY;
ALTER TABLE snippet_shares ENABLE ROW LEVEL SECURITY;

-- profiles: anyone can read, users can update their own
CREATE POLICY "Profiles are publicly readable"
  ON profiles FOR SELECT USING (true);

CREATE POLICY "Users can update own profile"
  ON profiles FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users can insert own profile"
  ON profiles FOR INSERT WITH CHECK (auth.uid() = id);

-- snippets: SELECT if public, or own, or shared with user
-- Uses SECURITY DEFINER function to avoid recursion with snippet_shares
CREATE POLICY "Snippets visible to owner, public, or shared"
  ON snippets FOR SELECT
  USING (
    is_public = true
    OR user_id = auth.uid()
    OR is_snippet_shared_with(id, auth.uid())
  );

CREATE POLICY "Users can insert own snippets"
  ON snippets FOR INSERT WITH CHECK (user_id = auth.uid());

CREATE POLICY "Users can update own snippets"
  ON snippets FOR UPDATE USING (user_id = auth.uid());

CREATE POLICY "Users can delete own snippets"
  ON snippets FOR DELETE USING (user_id = auth.uid());

-- tags: everyone can read, authenticated users can insert
CREATE POLICY "Tags are publicly readable"
  ON tags FOR SELECT USING (true);

CREATE POLICY "Authenticated users can insert tags"
  ON tags FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

-- snippet_tags: readable if user owns the snippet or snippet is public/shared
-- Uses SECURITY DEFINER functions to avoid recursion
CREATE POLICY "snippet_tags readable with snippet"
  ON snippet_tags FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM snippets s
      WHERE s.id = snippet_tags.snippet_id
        AND (s.is_public = true OR s.user_id = auth.uid())
    )
    OR is_snippet_shared_with(snippet_id, auth.uid())
  );

CREATE POLICY "Snippet owner can manage snippet_tags"
  ON snippet_tags FOR INSERT
  WITH CHECK (is_snippet_owner(snippet_id, auth.uid()));

CREATE POLICY "Snippet owner can delete snippet_tags"
  ON snippet_tags FOR DELETE
  USING (is_snippet_owner(snippet_id, auth.uid()));

-- snippet_shares: owner + shared user can view; only owner can insert/delete
-- Uses SECURITY DEFINER function to avoid recursion back to snippets
CREATE POLICY "Users can view relevant shares"
  ON snippet_shares FOR SELECT
  USING (
    shared_with = auth.uid()
    OR is_snippet_owner(snippet_id, auth.uid())
  );

CREATE POLICY "Snippet owner can insert shares"
  ON snippet_shares FOR INSERT
  WITH CHECK (is_snippet_owner(snippet_id, auth.uid()));

CREATE POLICY "Snippet owner can delete shares"
  ON snippet_shares FOR DELETE
  USING (is_snippet_owner(snippet_id, auth.uid()));

-- ─── 3. Auto-create profile on signup (trigger) ─────────────────

CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS trigger AS $$
BEGIN
  INSERT INTO profiles (id, username, display_name, avatar_url)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data ->> 'username', REPLACE(NEW.email, '@', '_')),
    COALESCE(NEW.raw_user_meta_data ->> 'display_name', NEW.email),
    NEW.raw_user_meta_data ->> 'avatar_url'
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION handle_new_user();

-- ─── 4. RPC: look up profile by email (for share feature) ──────

CREATE OR REPLACE FUNCTION get_profile_by_email(lookup_email text)
RETURNS SETOF profiles AS $$
BEGIN
  RETURN QUERY
    SELECT p.*
    FROM profiles p
    INNER JOIN auth.users u ON u.id = p.id
    WHERE u.email = lookup_email;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ─── 5. Seed Data ───────────────────────────────────────────────
-- NOTE: The seed data below uses placeholder UUIDs.
-- In production, create two test users via Supabase Auth first,
-- then replace 'USER_A_ID' and 'USER_B_ID' with real user IDs.
--
-- For local testing, you can:
--   1. Sign up two users via the app
--   2. Copy their UUIDs from auth.users
--   3. Replace the placeholders below and run the INSERT statements
--
-- Example (replace these after creating users):
--   USER A: alice@example.com / password123
--   USER B: bob@example.com   / password123

-- To auto-seed after creating users, uncomment and update the block below:

/*
DO $$
DECLARE
  user_a uuid := 'REPLACE-WITH-USER-A-UUID';
  user_b uuid := 'REPLACE-WITH-USER-B-UUID';
  tag_react uuid;
  tag_hooks uuid;
  tag_util uuid;
  tag_api uuid;
  tag_auth uuid;
  tag_css uuid;
  tag_db uuid;
  tag_cli uuid;
  s1 uuid; s2 uuid; s3 uuid; s4 uuid;
  s5 uuid; s6 uuid; s7 uuid; s8 uuid;
BEGIN
  -- Tags
  INSERT INTO tags (name) VALUES ('react')     RETURNING id INTO tag_react;
  INSERT INTO tags (name) VALUES ('hooks')     RETURNING id INTO tag_hooks;
  INSERT INTO tags (name) VALUES ('utility')   RETURNING id INTO tag_util;
  INSERT INTO tags (name) VALUES ('api')       RETURNING id INTO tag_api;
  INSERT INTO tags (name) VALUES ('auth')      RETURNING id INTO tag_auth;
  INSERT INTO tags (name) VALUES ('css')       RETURNING id INTO tag_css;
  INSERT INTO tags (name) VALUES ('database')  RETURNING id INTO tag_db;
  INSERT INTO tags (name) VALUES ('cli')       RETURNING id INTO tag_cli;

  -- Snippet 1: User A, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'React useDebounce Hook', 'typescript',
    'Custom hook for debouncing values in React',
    E'import { useState, useEffect } from "react";\n\nfunction useDebounce<T>(value: T, delay: number): T {\n  const [debouncedValue, setDebouncedValue] = useState(value);\n\n  useEffect(() => {\n    const timer = setTimeout(() => setDebouncedValue(value), delay);\n    return () => clearTimeout(timer);\n  }, [value, delay]);\n\n  return debouncedValue;\n}\n\nexport default useDebounce;',
    true)
  RETURNING id INTO s1;

  -- Snippet 2: User A, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Express Auth Middleware', 'typescript',
    'JWT authentication middleware for Express.js',
    E'import { Request, Response, NextFunction } from "express";\nimport jwt from "jsonwebtoken";\n\nexport function authMiddleware(req: Request, res: Response, next: NextFunction) {\n  const token = req.headers.authorization?.split(" ")[1];\n  if (!token) return res.status(401).json({ error: "No token provided" });\n\n  try {\n    const decoded = jwt.verify(token, process.env.JWT_SECRET!);\n    req.user = decoded;\n    next();\n  } catch {\n    res.status(401).json({ error: "Invalid token" });\n  }\n}',
    true)
  RETURNING id INTO s2;

  -- Snippet 3: User A, private
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Database Connection Pool', 'python',
    'PostgreSQL connection pool setup with psycopg2',
    E'import psycopg2\nfrom psycopg2 import pool\n\nclass Database:\n    _pool = None\n\n    @classmethod\n    def initialize(cls, minconn=1, maxconn=10):\n        cls._pool = pool.ThreadedConnectionPool(\n            minconn, maxconn,\n            host="localhost",\n            database="mydb",\n            user="postgres",\n            password="secret"\n        )\n\n    @classmethod\n    def get_connection(cls):\n        return cls._pool.getconn()\n\n    @classmethod\n    def return_connection(cls, conn):\n        cls._pool.putconn(conn)',
    false)
  RETURNING id INTO s3;

  -- Snippet 4: User A, private
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Tailwind CSS Grid Layout', 'html',
    'Responsive grid layout with Tailwind CSS',
    E'<div class="grid grid-cols-1 gap-4 md:grid-cols-2 lg:grid-cols-3">\n  <div class="rounded-lg border p-4 shadow-sm">\n    <h3 class="font-semibold">Card 1</h3>\n    <p class="text-gray-600">Description goes here</p>\n  </div>\n  <div class="rounded-lg border p-4 shadow-sm">\n    <h3 class="font-semibold">Card 2</h3>\n    <p class="text-gray-600">Description goes here</p>\n  </div>\n  <div class="rounded-lg border p-4 shadow-sm">\n    <h3 class="font-semibold">Card 3</h3>\n    <p class="text-gray-600">Description goes here</p>\n  </div>\n</div>',
    false)
  RETURNING id INTO s4;

  -- Snippet 5: User B, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'Bash Script Template', 'bash',
    'A reusable bash script template with error handling',
    E'#!/bin/bash\nset -euo pipefail\n\n# Colors\nRED=''\\033[0;31m''\nGREEN=''\\033[0;32m''\nNC=''\\033[0m''\n\nlog_info() { echo -e "${GREEN}[INFO]${NC} $1"; }\nlog_error() { echo -e "${RED}[ERROR]${NC} $1" >&2; }\n\ntrap ''log_error "Script failed on line $LINENO"'' ERR\n\nmain() {\n  log_info "Starting script..."\n  # Your code here\n  log_info "Done!"\n}\n\nmain "$@"',
    true)
  RETURNING id INTO s5;

  -- Snippet 6: User B, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'SQL Common Table Expression', 'sql',
    'Recursive CTE example for hierarchical data',
    E'WITH RECURSIVE category_tree AS (\n  -- Base case: top-level categories\n  SELECT id, name, parent_id, 0 AS depth\n  FROM categories\n  WHERE parent_id IS NULL\n\n  UNION ALL\n\n  -- Recursive case\n  SELECT c.id, c.name, c.parent_id, ct.depth + 1\n  FROM categories c\n  JOIN category_tree ct ON c.parent_id = ct.id\n)\nSELECT\n  id,\n  REPEAT(''  '', depth) || name AS indented_name,\n  depth\nFROM category_tree\nORDER BY depth, name;',
    true)
  RETURNING id INTO s6;

  -- Snippet 7: User B, private
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'Go HTTP Client with Retry', 'go',
    'HTTP client with exponential backoff retry',
    E'package httpclient\n\nimport (\n\t"fmt"\n\t"math"\n\t"net/http"\n\t"time"\n)\n\nfunc RequestWithRetry(url string, maxRetries int) (*http.Response, error) {\n\tvar resp *http.Response\n\tvar err error\n\n\tfor i := 0; i < maxRetries; i++ {\n\t\tresp, err = http.Get(url)\n\t\tif err == nil && resp.StatusCode < 500 {\n\t\t\treturn resp, nil\n\t\t}\n\n\t\tbackoff := time.Duration(math.Pow(2, float64(i))) * time.Second\n\t\tfmt.Printf("Retry %d/%d after %v\\n", i+1, maxRetries, backoff)\n\t\ttime.Sleep(backoff)\n\t}\n\n\treturn resp, fmt.Errorf("request failed after %d retries: %w", maxRetries, err)\n}',
    false)
  RETURNING id INTO s7;

  -- Snippet 8: User B, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'React Fetch Hook', 'typescript',
    'Simple data fetching hook with loading and error states',
    E'import { useState, useEffect } from "react";\n\ninterface UseFetchResult<T> {\n  data: T | null;\n  loading: boolean;\n  error: string | null;\n}\n\nfunction useFetch<T>(url: string): UseFetchResult<T> {\n  const [data, setData] = useState<T | null>(null);\n  const [loading, setLoading] = useState(true);\n  const [error, setError] = useState<string | null>(null);\n\n  useEffect(() => {\n    const controller = new AbortController();\n\n    fetch(url, { signal: controller.signal })\n      .then(res => res.json())\n      .then(setData)\n      .catch(err => {\n        if (err.name !== "AbortError") setError(err.message);\n      })\n      .finally(() => setLoading(false));\n\n    return () => controller.abort();\n  }, [url]);\n\n  return { data, loading, error };\n}',
    true)
  RETURNING id INTO s8;

  -- Snippet-Tag associations
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES
    (s1, tag_react), (s1, tag_hooks),
    (s2, tag_api), (s2, tag_auth),
    (s3, tag_db), (s3, tag_util),
    (s4, tag_css),
    (s5, tag_cli), (s5, tag_util),
    (s6, tag_db),
    (s7, tag_api),
    (s8, tag_react), (s8, tag_hooks), (s8, tag_api);

  -- Shares: User A shares snippet 3 (private) with User B
  INSERT INTO snippet_shares (snippet_id, shared_with)
  VALUES (s3, user_b);

  -- Shares: User B shares snippet 7 (private) with User A
  INSERT INTO snippet_shares (snippet_id, shared_with)
  VALUES (s7, user_a);

  RAISE NOTICE 'Seed data inserted successfully!';
END $$;
*/
