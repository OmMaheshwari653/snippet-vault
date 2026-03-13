-- ═══════════════════════════════════════════════════════════════════
-- SnippetVault — COMPLETE DATABASE FIX
-- Run this ONCE in Supabase SQL Editor → fixes ALL issues
-- Safe to run multiple times (idempotent)
-- ═══════════════════════════════════════════════════════════════════

-- ╔═══════════════════════════════════════╗
-- ║ STEP 1: CREATE TABLES (if missing)    ║
-- ╚═══════════════════════════════════════╝

CREATE TABLE IF NOT EXISTS profiles (
  id         uuid PRIMARY KEY REFERENCES auth.users ON DELETE CASCADE,
  username   text UNIQUE NOT NULL,
  display_name text NOT NULL,
  avatar_url text,
  created_at timestamptz DEFAULT now()
);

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

CREATE TABLE IF NOT EXISTS tags (
  id   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text UNIQUE NOT NULL
);

CREATE TABLE IF NOT EXISTS snippet_tags (
  snippet_id uuid NOT NULL REFERENCES snippets(id) ON DELETE CASCADE,
  tag_id     uuid NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
  PRIMARY KEY (snippet_id, tag_id)
);

CREATE TABLE IF NOT EXISTS snippet_shares (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  snippet_id  uuid NOT NULL REFERENCES snippets(id) ON DELETE CASCADE,
  shared_with uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  created_at  timestamptz DEFAULT now(),
  UNIQUE(snippet_id, shared_with)
);

-- ╔═══════════════════════════════════════╗
-- ║ STEP 2: ENABLE RLS ON ALL TABLES     ║
-- ╚═══════════════════════════════════════╝

ALTER TABLE profiles       ENABLE ROW LEVEL SECURITY;
ALTER TABLE snippets       ENABLE ROW LEVEL SECURITY;
ALTER TABLE tags           ENABLE ROW LEVEL SECURITY;
ALTER TABLE snippet_tags   ENABLE ROW LEVEL SECURITY;
ALTER TABLE snippet_shares ENABLE ROW LEVEL SECURITY;

-- ╔═══════════════════════════════════════╗
-- ║ STEP 3: DROP ALL EXISTING POLICIES   ║
-- ╚═══════════════════════════════════════╝

-- profiles
DROP POLICY IF EXISTS "Profiles are publicly readable" ON profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON profiles;
DROP POLICY IF EXISTS "Users can insert own profile" ON profiles;

-- snippets
DROP POLICY IF EXISTS "Snippets visible to owner, public, or shared" ON snippets;
DROP POLICY IF EXISTS "Users can insert own snippets" ON snippets;
DROP POLICY IF EXISTS "Users can update own snippets" ON snippets;
DROP POLICY IF EXISTS "Users can delete own snippets" ON snippets;

-- tags
DROP POLICY IF EXISTS "Tags are publicly readable" ON tags;
DROP POLICY IF EXISTS "Authenticated users can insert tags" ON tags;

-- snippet_tags
DROP POLICY IF EXISTS "snippet_tags readable with snippet" ON snippet_tags;
DROP POLICY IF EXISTS "Snippet owner can manage snippet_tags" ON snippet_tags;
DROP POLICY IF EXISTS "Snippet owner can delete snippet_tags" ON snippet_tags;

-- snippet_shares
DROP POLICY IF EXISTS "Snippet owner can view shares" ON snippet_shares;
DROP POLICY IF EXISTS "Snippet owner can insert shares" ON snippet_shares;
DROP POLICY IF EXISTS "Snippet owner can delete shares" ON snippet_shares;
DROP POLICY IF EXISTS "Users can view relevant shares" ON snippet_shares;

-- ╔═══════════════════════════════════════╗
-- ║ STEP 4: HELPER FUNCTIONS             ║
-- ║ (SECURITY DEFINER = bypass RLS)      ║
-- ╚═══════════════════════════════════════╝

CREATE OR REPLACE FUNCTION is_snippet_shared_with(snippet_uuid uuid, user_uuid uuid)
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM snippet_shares
    WHERE snippet_id = snippet_uuid AND shared_with = user_uuid
  );
$$;

CREATE OR REPLACE FUNCTION is_snippet_owner(snippet_uuid uuid, user_uuid uuid)
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM snippets
    WHERE id = snippet_uuid AND user_id = user_uuid
  );
$$;

-- Auto-create profile on signup
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS trigger AS $$
BEGIN
  INSERT INTO profiles (id, username, display_name, avatar_url)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data ->> 'username', REPLACE(NEW.email, '@', '_')),
    COALESCE(NEW.raw_user_meta_data ->> 'display_name', split_part(NEW.email, '@', 1)),
    NEW.raw_user_meta_data ->> 'avatar_url'
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- RPC: look up profile by email (for share feature)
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

-- ╔═══════════════════════════════════════╗
-- ║ STEP 5: RECREATE ALL RLS POLICIES    ║
-- ╚═══════════════════════════════════════╝

-- ── profiles ──
CREATE POLICY "Profiles are publicly readable"
  ON profiles FOR SELECT USING (true);

CREATE POLICY "Users can update own profile"
  ON profiles FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users can insert own profile"
  ON profiles FOR INSERT WITH CHECK (auth.uid() = id);

-- ── snippets ──
CREATE POLICY "Snippets visible to owner, public, or shared"
  ON snippets FOR SELECT
  USING (
    is_public = true
    OR user_id = auth.uid()
    OR is_snippet_shared_with(id, auth.uid())
  );

CREATE POLICY "Users can insert own snippets"
  ON snippets FOR INSERT
  WITH CHECK (user_id = auth.uid());

CREATE POLICY "Users can update own snippets"
  ON snippets FOR UPDATE
  USING (user_id = auth.uid());

CREATE POLICY "Users can delete own snippets"
  ON snippets FOR DELETE
  USING (user_id = auth.uid());

-- ── tags ──
CREATE POLICY "Tags are publicly readable"
  ON tags FOR SELECT USING (true);

CREATE POLICY "Authenticated users can insert tags"
  ON tags FOR INSERT
  WITH CHECK (auth.uid() IS NOT NULL);

-- ── snippet_tags ──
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

-- ── snippet_shares ──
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

-- ╔═══════════════════════════════════════╗
-- ║ STEP 6: SIGNUP TRIGGER               ║
-- ╚═══════════════════════════════════════╝

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION handle_new_user();

-- ╔═══════════════════════════════════════╗
-- ║ STEP 7: CREATE SEED USERS + PROFILES ║
-- ╚═══════════════════════════════════════╝

-- Create two test users directly in auth.users
-- Password for both: Test@1234
-- alice@snippetvault.dev / bob@snippetvault.dev

DO $$
DECLARE
  user_a_id uuid := gen_random_uuid();
  user_b_id uuid := gen_random_uuid();
BEGIN
  -- Only create if these emails don't already exist
  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE email = 'alice@snippetvault.dev') THEN
    INSERT INTO auth.users (
      id, instance_id, aud, role, email, encrypted_password,
      email_confirmed_at, created_at, updated_at,
      raw_app_meta_data, raw_user_meta_data, is_super_admin, confirmation_token
    ) VALUES (
      user_a_id,
      '00000000-0000-0000-0000-000000000000',
      'authenticated', 'authenticated',
      'alice@snippetvault.dev',
      crypt('Test@1234', gen_salt('bf')),
      now(), now(), now(),
      '{"provider":"email","providers":["email"]}'::jsonb,
      '{"username":"alice","display_name":"Alice Johnson"}'::jsonb,
      false, ''
    );

    -- Also create an identity for the user
    INSERT INTO auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
    VALUES (
      gen_random_uuid(), user_a_id, user_a_id::text,
      jsonb_build_object('sub', user_a_id::text, 'email', 'alice@snippetvault.dev', 'email_verified', true, 'phone_verified', false),
      'email', now(), now(), now()
    );

    RAISE NOTICE 'Created user Alice: %', user_a_id;
  ELSE
    SELECT id INTO user_a_id FROM auth.users WHERE email = 'alice@snippetvault.dev';
    RAISE NOTICE 'Alice already exists: %', user_a_id;
  END IF;

  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE email = 'bob@snippetvault.dev') THEN
    INSERT INTO auth.users (
      id, instance_id, aud, role, email, encrypted_password,
      email_confirmed_at, created_at, updated_at,
      raw_app_meta_data, raw_user_meta_data, is_super_admin, confirmation_token
    ) VALUES (
      user_b_id,
      '00000000-0000-0000-0000-000000000000',
      'authenticated', 'authenticated',
      'bob@snippetvault.dev',
      crypt('Test@1234', gen_salt('bf')),
      now(), now(), now(),
      '{"provider":"email","providers":["email"]}'::jsonb,
      '{"username":"bob","display_name":"Bob Smith"}'::jsonb,
      false, ''
    );

    INSERT INTO auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
    VALUES (
      gen_random_uuid(), user_b_id, user_b_id::text,
      jsonb_build_object('sub', user_b_id::text, 'email', 'bob@snippetvault.dev', 'email_verified', true, 'phone_verified', false),
      'email', now(), now(), now()
    );

    RAISE NOTICE 'Created user Bob: %', user_b_id;
  ELSE
    SELECT id INTO user_b_id FROM auth.users WHERE email = 'bob@snippetvault.dev';
    RAISE NOTICE 'Bob already exists: %', user_b_id;
  END IF;

  -- Ensure profiles exist (trigger should have fired, but just in case)
  INSERT INTO profiles (id, username, display_name)
  VALUES (user_a_id, 'alice', 'Alice Johnson')
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO profiles (id, username, display_name)
  VALUES (user_b_id, 'bob', 'Bob Smith')
  ON CONFLICT (id) DO NOTHING;

END $$;

-- Also backfill any other existing users who don't have profiles
INSERT INTO profiles (id, username, display_name)
SELECT
  u.id,
  COALESCE(u.raw_user_meta_data ->> 'username', REPLACE(u.email, '@', '_')),
  COALESCE(u.raw_user_meta_data ->> 'display_name', split_part(u.email, '@', 1))
FROM auth.users u
WHERE NOT EXISTS (SELECT 1 FROM profiles p WHERE p.id = u.id)
ON CONFLICT (id) DO NOTHING;

-- ╔═══════════════════════════════════════════════════╗
-- ║ STEP 8: CLEAN OLD DATA + SEED 40 SNIPPETS       ║
-- ╚═══════════════════════════════════════════════════╝

-- Wipe old snippet data (keeps users & profiles)
TRUNCATE snippet_shares, snippet_tags, snippets, tags CASCADE;

DO $$
DECLARE
  ua uuid; ub uuid;
  tr uuid; th uuid; tu uuid; ta uuid; tau uuid;
  tc uuid; td uuid; tcl uuid; tp uuid; ts uuid;
  tn uuid; tse uuid;
  sid uuid;
BEGIN
  SELECT id INTO ua FROM auth.users WHERE email = 'alice@snippetvault.dev';
  SELECT id INTO ub FROM auth.users WHERE email = 'bob@snippetvault.dev';
  IF ua IS NULL OR ub IS NULL THEN
    RAISE EXCEPTION 'Seed users alice/bob not found.';
  END IF;

  -- 12 Tags
  INSERT INTO tags (name) VALUES ('react')      ON CONFLICT (name) DO UPDATE SET name=EXCLUDED.name RETURNING id INTO tr;
  INSERT INTO tags (name) VALUES ('hooks')      ON CONFLICT (name) DO UPDATE SET name=EXCLUDED.name RETURNING id INTO th;
  INSERT INTO tags (name) VALUES ('utility')    ON CONFLICT (name) DO UPDATE SET name=EXCLUDED.name RETURNING id INTO tu;
  INSERT INTO tags (name) VALUES ('api')        ON CONFLICT (name) DO UPDATE SET name=EXCLUDED.name RETURNING id INTO ta;
  INSERT INTO tags (name) VALUES ('auth')       ON CONFLICT (name) DO UPDATE SET name=EXCLUDED.name RETURNING id INTO tau;
  INSERT INTO tags (name) VALUES ('css')        ON CONFLICT (name) DO UPDATE SET name=EXCLUDED.name RETURNING id INTO tc;
  INSERT INTO tags (name) VALUES ('database')   ON CONFLICT (name) DO UPDATE SET name=EXCLUDED.name RETURNING id INTO td;
  INSERT INTO tags (name) VALUES ('cli')        ON CONFLICT (name) DO UPDATE SET name=EXCLUDED.name RETURNING id INTO tcl;
  INSERT INTO tags (name) VALUES ('python')     ON CONFLICT (name) DO UPDATE SET name=EXCLUDED.name RETURNING id INTO tp;
  INSERT INTO tags (name) VALUES ('sql')        ON CONFLICT (name) DO UPDATE SET name=EXCLUDED.name RETURNING id INTO ts;
  INSERT INTO tags (name) VALUES ('node')       ON CONFLICT (name) DO UPDATE SET name=EXCLUDED.name RETURNING id INTO tn;
  INSERT INTO tags (name) VALUES ('security')   ON CONFLICT (name) DO UPDATE SET name=EXCLUDED.name RETURNING id INTO tse;

  -- ════════════════════════════════════════════════════
  -- ALICE — 20 snippets (15 public, 5 private)
  -- ════════════════════════════════════════════════════

  -- 1 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'React useDebounce Hook','typescript','Custom hook for debouncing values',
  E'import { useState, useEffect } from \"react\";\n\nexport function useDebounce<T>(value: T, delay: number): T {\n  const [debounced, setDebounced] = useState(value);\n  useEffect(() => {\n    const t = setTimeout(() => setDebounced(value), delay);\n    return () => clearTimeout(t);\n  }, [value, delay]);\n  return debounced;\n}', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tr),(sid, th);

  -- 2 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'Express Auth Middleware','typescript','JWT middleware for Express',
  E'import jwt from \"jsonwebtoken\";\nimport { Request, Response, NextFunction } from \"express\";\n\nexport function auth(req: Request, res: Response, next: NextFunction) {\n  const token = req.headers.authorization?.split(\" \")[1];\n  if (!token) return res.status(401).json({ error: \"No token\" });\n  try {\n    req.user = jwt.verify(token, process.env.JWT_SECRET!);\n    next();\n  } catch {\n    res.status(401).json({ error: \"Invalid token\" });\n  }\n}', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, ta),(sid, tau),(sid, tn);

  -- 3 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'Array Chunk Utility','typescript','Split an array into chunks of N',
  E'function chunk<T>(arr: T[], size: number): T[][] {\n  const result: T[][] = [];\n  for (let i = 0; i < arr.length; i += size) {\n    result.push(arr.slice(i, i + size));\n  }\n  return result;\n}', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tu);

  -- 4 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'CSS Glassmorphism Card','css','Frosted glass effect card',
  E'.glass-card {\n  background: rgba(255, 255, 255, 0.15);\n  backdrop-filter: blur(12px);\n  -webkit-backdrop-filter: blur(12px);\n  border: 1px solid rgba(255, 255, 255, 0.2);\n  border-radius: 16px;\n  padding: 24px;\n  box-shadow: 0 8px 32px rgba(0, 0, 0, 0.1);\n}', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tc);

  -- 5 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'Python List Flatten','python','Recursively flatten nested lists',
  E'def flatten(lst):\n    result = []\n    for item in lst:\n        if isinstance(item, list):\n            result.extend(flatten(item))\n        else:\n            result.append(item)\n    return result\n\n# Usage: flatten([1, [2, [3, 4]], 5]) => [1, 2, 3, 4, 5]', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tp),(sid, tu);

  -- 6 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'React useLocalStorage Hook','typescript','Persist state in localStorage',
  E'import { useState, useEffect } from \"react\";\n\nexport function useLocalStorage<T>(key: string, initial: T) {\n  const [value, setValue] = useState<T>(() => {\n    const stored = localStorage.getItem(key);\n    return stored ? JSON.parse(stored) : initial;\n  });\n\n  useEffect(() => {\n    localStorage.setItem(key, JSON.stringify(value));\n  }, [key, value]);\n\n  return [value, setValue] as const;\n}', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tr),(sid, th);

  -- 7 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'SQL Window Functions','sql','Running total with window function',
  E'SELECT\n  order_date,\n  amount,\n  SUM(amount) OVER (ORDER BY order_date) AS running_total,\n  ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_date) AS row_num,\n  LAG(amount) OVER (ORDER BY order_date) AS prev_amount\nFROM orders\nORDER BY order_date;', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, td),(sid, ts);

  -- 8 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'Node.js File Watcher','typescript','Watch directory for file changes',
  E'import { watch } from \"fs\";\nimport { join } from \"path\";\n\nconst dir = \"./src\";\n\nwatch(dir, { recursive: true }, (event, filename) => {\n  if (!filename) return;\n  const path = join(dir, filename);\n  console.log(`[${event}] ${path}`);\n});', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tn),(sid, tu);

  -- 9 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'Tailwind Responsive Navbar','html','Mobile-friendly navigation bar',
  E'<nav class=\"bg-white shadow\">\n  <div class=\"max-w-7xl mx-auto px-4 flex items-center justify-between h-16\">\n    <a href=\"/\" class=\"text-xl font-bold\">Brand</a>\n    <div class=\"hidden md:flex gap-6\">\n      <a href=\"/about\" class=\"hover:text-blue-600\">About</a>\n      <a href=\"/blog\" class=\"hover:text-blue-600\">Blog</a>\n      <a href=\"/contact\" class=\"hover:text-blue-600\">Contact</a>\n    </div>\n  </div>\n</nav>', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tc);

  -- 10 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'Python Decorator Timer','python','Measure function execution time',
  E'import time\nfrom functools import wraps\n\ndef timer(func):\n    @wraps(func)\n    def wrapper(*args, **kwargs):\n        start = time.perf_counter()\n        result = func(*args, **kwargs)\n        elapsed = time.perf_counter() - start\n        print(f\"{func.__name__} took {elapsed:.4f}s\")\n        return result\n    return wrapper\n\n@timer\ndef slow_fn():\n    time.sleep(1)', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tp),(sid, tu);

  -- 11 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'React Context Theme','typescript','Dark/light theme context provider',
  E'import { createContext, useContext, useState, ReactNode } from \"react\";\n\ntype Theme = \"light\" | \"dark\";\nconst ThemeCtx = createContext<{ theme: Theme; toggle: () => void }>(null!);\n\nexport function ThemeProvider({ children }: { children: ReactNode }) {\n  const [theme, setTheme] = useState<Theme>(\"light\");\n  const toggle = () => setTheme(t => t === \"light\" ? \"dark\" : \"light\");\n  return <ThemeCtx.Provider value={{ theme, toggle }}>{children}</ThemeCtx.Provider>;\n}\n\nexport const useTheme = () => useContext(ThemeCtx);', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tr);

  -- 12 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'Bash Find & Replace','bash','Recursive find and replace in files',
  E'#!/bin/bash\nset -euo pipefail\n\nOLD=\"$1\"\nNEW=\"$2\"\nDIR=\"${3:-.}\"\n\nfind \"$DIR\" -type f -name \"*.ts\" -exec sed -i \"s/$OLD/$NEW/g\" {} +\necho \"Replaced ''$OLD'' with ''$NEW'' in $DIR\"', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tcl),(sid, tu);

  -- 13 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'Zod Schema Validation','typescript','Type-safe form validation with Zod',
  E'import { z } from \"zod\";\n\nconst UserSchema = z.object({\n  name: z.string().min(2).max(50),\n  email: z.string().email(),\n  age: z.number().int().min(13).max(120),\n  role: z.enum([\"admin\", \"user\", \"guest\"]),\n});\n\ntype User = z.infer<typeof UserSchema>;\n\nconst result = UserSchema.safeParse(input);\nif (!result.success) console.log(result.error.flatten());', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tu),(sid, ta);

  -- 14 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'CSS Grid Auto-fill','css','Responsive grid without media queries',
  E'.auto-grid {\n  display: grid;\n  grid-template-columns: repeat(auto-fill, minmax(280px, 1fr));\n  gap: 1.5rem;\n  padding: 1rem;\n}\n\n.auto-grid > .card {\n  background: white;\n  border-radius: 12px;\n  padding: 1.5rem;\n  box-shadow: 0 1px 3px rgba(0,0,0,0.1);\n}', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tc);

  -- 15 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'SQL Upsert Pattern','sql','Insert or update on conflict',
  E'INSERT INTO products (sku, name, price, stock)\nVALUES (''ABC123'', ''Widget'', 29.99, 100)\nON CONFLICT (sku) DO UPDATE SET\n  name = EXCLUDED.name,\n  price = EXCLUDED.price,\n  stock = products.stock + EXCLUDED.stock,\n  updated_at = now();', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, td),(sid, ts);

  -- 16 (PRIVATE)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'My AWS Config','bash','Personal AWS CLI setup script',
  E'#!/bin/bash\nexport AWS_REGION=\"us-east-1\"\nexport AWS_PROFILE=\"personal\"\n\naws configure set region $AWS_REGION\naws configure set output json\necho \"AWS configured for $AWS_PROFILE\"', false) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tcl);

  -- 17 (PRIVATE)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'Database Migration Draft','sql','WIP schema migration',
  E'-- TODO: Review before running in production\nALTER TABLE users ADD COLUMN phone text;\nALTER TABLE users ADD COLUMN verified_at timestamptz;\nCREATE INDEX idx_users_phone ON users (phone) WHERE phone IS NOT NULL;', false) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, td),(sid, ts);

  -- 18 (PRIVATE)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'API Key Rotation Script','python','Rotate API keys for services',
  E'import secrets\nimport json\nfrom pathlib import Path\n\ndef rotate_key(service: str):\n    new_key = secrets.token_urlsafe(32)\n    config = Path(\".keys.json\")\n    keys = json.loads(config.read_text()) if config.exists() else {}\n    keys[service] = new_key\n    config.write_text(json.dumps(keys, indent=2))\n    print(f\"Rotated key for {service}\")\n    return new_key', false) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tp),(sid, tse);

  -- 19 (PRIVATE)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'Docker Compose Dev Stack','yaml','Personal dev environment compose',
  E'version: \"3.8\"\nservices:\n  db:\n    image: postgres:16\n    environment:\n      POSTGRES_PASSWORD: devpass\n    ports: [\"5432:5432\"]\n    volumes: [pgdata:/var/lib/postgresql/data]\n  redis:\n    image: redis:7-alpine\n    ports: [\"6379:6379\"]\nvolumes:\n  pgdata:', false) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, td),(sid, tcl);

  -- 20 (PRIVATE)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ua,'JWT Secret Generator','typescript','Generate secure JWT secrets',
  E'import { randomBytes } from \"crypto\";\n\nfunction generateSecret(bytes = 64): string {\n  return randomBytes(bytes).toString(\"base64url\");\n}\n\nconsole.log(\"ACCESS_TOKEN_SECRET=\", generateSecret());\nconsole.log(\"REFRESH_TOKEN_SECRET=\", generateSecret());', false) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tse),(sid, tn);

  -- ════════════════════════════════════════════════════
  -- BOB — 20 snippets (15 public, 5 private)
  -- ════════════════════════════════════════════════════

  -- 21 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'Go HTTP Retry Client','go','HTTP client with exponential backoff',
  E'package httpclient\n\nimport (\n\t\"fmt\"; \"math\"; \"net/http\"; \"time\"\n)\n\nfunc Retry(url string, max int) (*http.Response, error) {\n\tfor i := 0; i < max; i++ {\n\t\tresp, err := http.Get(url)\n\t\tif err == nil && resp.StatusCode < 500 {\n\t\t\treturn resp, nil\n\t\t}\n\t\ttime.Sleep(time.Duration(math.Pow(2, float64(i))) * time.Second)\n\t}\n\treturn nil, fmt.Errorf(\"failed after %d retries\", max)\n}', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, ta);

  -- 22 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'React useFetch Hook','typescript','Data fetching with loading & error',
  E'import { useState, useEffect } from \"react\";\n\nexport function useFetch<T>(url: string) {\n  const [data, setData] = useState<T | null>(null);\n  const [loading, setLoading] = useState(true);\n  const [error, setError] = useState<string | null>(null);\n  useEffect(() => {\n    const ctrl = new AbortController();\n    fetch(url, { signal: ctrl.signal })\n      .then(r => r.json()).then(setData)\n      .catch(e => { if (e.name !== \"AbortError\") setError(e.message); })\n      .finally(() => setLoading(false));\n    return () => ctrl.abort();\n  }, [url]);\n  return { data, loading, error };\n}', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tr),(sid, th),(sid, ta);

  -- 23 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'Bash Script Template','bash','Reusable bash template with error handling',
  E'#!/bin/bash\nset -euo pipefail\n\nlog() { echo \"[$(date +%%H:%%M:%%S)] $1\"; }\ntrap ''log \"FAILED on line $LINENO\"'' ERR\n\nmain() {\n  log \"Starting...\"\n  # your code here\n  log \"Done!\"\n}\n\nmain \"$@\"', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tcl),(sid, tu);

  -- 24 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'SQL Recursive CTE','sql','Traverse hierarchical data',
  E'WITH RECURSIVE tree AS (\n  SELECT id, name, parent_id, 0 AS depth\n  FROM categories WHERE parent_id IS NULL\n  UNION ALL\n  SELECT c.id, c.name, c.parent_id, t.depth + 1\n  FROM categories c JOIN tree t ON c.parent_id = t.id\n)\nSELECT id, repeat(''  '', depth) || name AS label, depth\nFROM tree ORDER BY depth, name;', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, td),(sid, ts);

  -- 25 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'Python FastAPI CRUD','python','Minimal REST API with FastAPI',
  E'from fastapi import FastAPI, HTTPException\nfrom pydantic import BaseModel\n\napp = FastAPI()\nitems: dict[int, str] = {}\n\nclass Item(BaseModel):\n    name: str\n\n@app.get(\"/items/{id}\")\ndef read(id: int):\n    if id not in items: raise HTTPException(404)\n    return {\"id\": id, \"name\": items[id]}\n\n@app.post(\"/items\")\ndef create(item: Item):\n    id = len(items) + 1\n    items[id] = item.name\n    return {\"id\": id}', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tp),(sid, ta);

  -- 26 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'Rust Error Handling','rust','Custom error type with Display + From',
  E'use std::fmt;\nuse std::io;\n\n#[derive(Debug)]\nenum AppError {\n    Io(io::Error),\n    Parse(String),\n}\n\nimpl fmt::Display for AppError {\n    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {\n        match self {\n            Self::Io(e) => write!(f, \"IO error: {e}\"),\n            Self::Parse(msg) => write!(f, \"Parse error: {msg}\"),\n        }\n    }\n}\n\nimpl From<io::Error> for AppError {\n    fn from(e: io::Error) -> Self { Self::Io(e) }\n}', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tu);

  -- 27 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'CSS Dark Mode Toggle','css','System-aware dark mode with CSS vars',
  E':root {\n  --bg: #ffffff;\n  --fg: #1a1a1a;\n  --accent: #3b82f6;\n}\n\n@media (prefers-color-scheme: dark) {\n  :root {\n    --bg: #0f172a;\n    --fg: #e2e8f0;\n    --accent: #60a5fa;\n  }\n}\n\nbody {\n  background: var(--bg);\n  color: var(--fg);\n  transition: background 0.3s, color 0.3s;\n}', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tc);

  -- 28 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'TypeScript Type Guards','typescript','User-defined type guard functions',
  E'interface Cat { meow(): void; }\ninterface Dog { bark(): void; }\ntype Pet = Cat | Dog;\n\nfunction isCat(pet: Pet): pet is Cat {\n  return \"meow\" in pet;\n}\n\nfunction handlePet(pet: Pet) {\n  if (isCat(pet)) {\n    pet.meow(); // TypeScript knows it''s a Cat\n  } else {\n    pet.bark(); // TypeScript knows it''s a Dog\n  }\n}', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tu);

  -- 29 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'Node.js Rate Limiter','typescript','Simple in-memory rate limiter',
  E'const hits = new Map<string, number[]>();\n\nexport function rateLimit(key: string, max: number, windowMs: number): boolean {\n  const now = Date.now();\n  const timestamps = (hits.get(key) ?? []).filter(t => now - t < windowMs);\n  if (timestamps.length >= max) return false;\n  timestamps.push(now);\n  hits.set(key, timestamps);\n  return true;\n}\n\n// Usage: if (!rateLimit(ip, 100, 60_000)) return res.status(429).end();', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tn),(sid, tse),(sid, ta);

  -- 30 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'Python Retry Decorator','python','Retry with exponential backoff',
  E'import time\nfrom functools import wraps\n\ndef retry(max_attempts=3, backoff=2):\n    def decorator(func):\n        @wraps(func)\n        def wrapper(*args, **kwargs):\n            for attempt in range(max_attempts):\n                try:\n                    return func(*args, **kwargs)\n                except Exception as e:\n                    if attempt == max_attempts - 1:\n                        raise\n                    time.sleep(backoff ** attempt)\n        return wrapper\n    return decorator', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tp),(sid, tu);

  -- 31 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'React Intersection Observer','typescript','Detect when element enters viewport',
  E'import { useEffect, useRef, useState } from \"react\";\n\nexport function useInView(threshold = 0.1) {\n  const ref = useRef<HTMLDivElement>(null);\n  const [inView, setInView] = useState(false);\n  useEffect(() => {\n    if (!ref.current) return;\n    const obs = new IntersectionObserver(\n      ([e]) => setInView(e.isIntersecting),\n      { threshold }\n    );\n    obs.observe(ref.current);\n    return () => obs.disconnect();\n  }, [threshold]);\n  return { ref, inView };\n}', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tr),(sid, th);

  -- 32 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'Go Graceful Shutdown','go','HTTP server with graceful shutdown',
  E'package main\n\nimport (\n\t\"context\"; \"log\"; \"net/http\"; \"os\"; \"os/signal\"; \"time\"\n)\n\nfunc main() {\n\tsrv := &http.Server{Addr: \":8080\"}\n\tgo func() { log.Fatal(srv.ListenAndServe()) }()\n\n\tquit := make(chan os.Signal, 1)\n\tsignal.Notify(quit, os.Interrupt)\n\t<-quit\n\n\tctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)\n\tdefer cancel()\n\tsrv.Shutdown(ctx)\n\tlog.Println(\"Server stopped\")\n}', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, ta);

  -- 33 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'SQL Pivot Table','sql','Turn rows into columns with FILTER',
  E'SELECT\n  product,\n  COUNT(*) FILTER (WHERE status = ''pending'')   AS pending,\n  COUNT(*) FILTER (WHERE status = ''shipped'')   AS shipped,\n  COUNT(*) FILTER (WHERE status = ''delivered'') AS delivered\nFROM orders\nGROUP BY product\nORDER BY product;', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, td),(sid, ts);

  -- 34 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'CSS Skeleton Loader','css','Animated loading placeholder',
  E'.skeleton {\n  background: linear-gradient(90deg, #e2e8f0 25%, #f1f5f9 50%, #e2e8f0 75%);\n  background-size: 200% 100%;\n  animation: shimmer 1.5s infinite;\n  border-radius: 8px;\n}\n\n@keyframes shimmer {\n  0%   { background-position: -200% 0; }\n  100% { background-position: 200% 0; }\n}\n\n.skeleton-text { height: 16px; margin: 8px 0; }\n.skeleton-avatar { width: 40px; height: 40px; border-radius: 50%; }', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tc);

  -- 35 (public)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'Bash Disk Usage Alert','bash','Alert when disk usage exceeds threshold',
  E'#!/bin/bash\nset -euo pipefail\n\nTHRESHOLD=80\nUSAGE=$(df / | awk ''NR==2 {print $5}'' | tr -d ''%'')\n\nif [ \"$USAGE\" -gt \"$THRESHOLD\" ]; then\n  echo \"WARNING: Disk usage at ${USAGE}%% (threshold: ${THRESHOLD}%%)\"\n  # send alert: curl -X POST ...\n  exit 1\nfi\n\necho \"Disk OK: ${USAGE}%%\"', true) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tcl);

  -- 36 (PRIVATE)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'Database Connection Pool','python','PostgreSQL connection pool setup',
  E'import psycopg2\nfrom psycopg2 import pool\n\nclass Database:\n    _pool = None\n\n    @classmethod\n    def init(cls, minconn=1, maxconn=10):\n        cls._pool = pool.ThreadedConnectionPool(\n            minconn, maxconn,\n            host=\"localhost\", database=\"mydb\",\n            user=\"postgres\", password=\"secret\"\n        )\n\n    @classmethod\n    def conn(cls):\n        return cls._pool.getconn()', false) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tp),(sid, td);

  -- 37 (PRIVATE)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'Tailwind Grid Layout','html','Responsive card grid draft',
  E'<div class=\"grid grid-cols-1 gap-4 md:grid-cols-2 lg:grid-cols-3\">\n  <div class=\"rounded-lg border p-4 shadow-sm\">\n    <h3 class=\"font-semibold\">Card 1</h3>\n    <p class=\"text-gray-600\">Content here</p>\n  </div>\n  <div class=\"rounded-lg border p-4 shadow-sm\">\n    <h3 class=\"font-semibold\">Card 2</h3>\n    <p class=\"text-gray-600\">Content here</p>\n  </div>\n</div>', false) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tc);

  -- 38 (PRIVATE)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'SSH Tunnel Script','bash','Port-forward through SSH',
  E'#!/bin/bash\nset -euo pipefail\n\nREMOTE_HOST=\"myserver.com\"\nREMOTE_PORT=5432\nLOCAL_PORT=15432\n\nssh -N -L ${LOCAL_PORT}:localhost:${REMOTE_PORT} ${REMOTE_HOST} &\nSSH_PID=$!\necho \"Tunnel open: localhost:${LOCAL_PORT} -> ${REMOTE_HOST}:${REMOTE_PORT} (PID: $SSH_PID)\"\ntrap \"kill $SSH_PID\" EXIT\nwait', false) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tcl),(sid, tse);

  -- 39 (PRIVATE)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'Redis Cache Helper','typescript','Simple cache-aside pattern with Redis',
  E'import Redis from \"ioredis\";\nconst redis = new Redis();\n\nexport async function cached<T>(key: string, ttl: number, fn: () => Promise<T>): Promise<T> {\n  const hit = await redis.get(key);\n  if (hit) return JSON.parse(hit);\n  const data = await fn();\n  await redis.setex(key, ttl, JSON.stringify(data));\n  return data;\n}\n\n// Usage: const user = await cached(`user:${id}`, 300, () => db.getUser(id));', false) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tn),(sid, td);

  -- 40 (PRIVATE)
  INSERT INTO snippets (user_id,title,language,description,code,is_public) VALUES
  (ub,'Env Validation Helper','typescript','Validate required env vars at startup',
  E'function requireEnv(name: string): string {\n  const val = process.env[name];\n  if (!val) throw new Error(`Missing env var: ${name}`);\n  return val;\n}\n\nexport const config = {\n  dbUrl: requireEnv(\"DATABASE_URL\"),\n  jwtSecret: requireEnv(\"JWT_SECRET\"),\n  port: parseInt(process.env.PORT ?? \"3000\", 10),\n};', false) RETURNING id INTO sid;
  INSERT INTO snippet_tags VALUES (sid, tn),(sid, tse);

  -- ════════════════════════════════════════════════════
  -- CROSS-SHARES (private snippets shared between users)
  -- ════════════════════════════════════════════════════

  -- Share Alice's private snippets 16,17 with Bob
  INSERT INTO snippet_shares (snippet_id, shared_with)
  SELECT id, ub FROM snippets WHERE user_id = ua AND is_public = false LIMIT 2;

  -- Share Bob's private snippets 36,37 with Alice
  INSERT INTO snippet_shares (snippet_id, shared_with)
  SELECT id, ua FROM snippets WHERE user_id = ub AND is_public = false LIMIT 2;

  RAISE NOTICE 'Done! 40 snippets (30 public, 10 private), 12 tags, 4 cross-shares.';
END $$;
