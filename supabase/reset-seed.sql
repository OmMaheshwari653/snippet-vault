-- ═══════════════════════════════════════════════════════════════════
-- RESET: Run this BEFORE fix-rls-recursion.sql if you want a fresh start
-- This clears all existing snippets, tags, shares so seed can run again
-- Does NOT delete users/profiles
-- ═══════════════════════════════════════════════════════════════════

TRUNCATE snippet_shares CASCADE;
TRUNCATE snippet_tags CASCADE;
TRUNCATE snippets CASCADE;
TRUNCATE tags CASCADE;

-- If you also want to delete the seed users (alice/bob) uncomment below:
-- DELETE FROM profiles WHERE username IN ('alice', 'bob');
-- DELETE FROM auth.users WHERE email IN ('alice@snippetvault.dev', 'bob@snippetvault.dev');
