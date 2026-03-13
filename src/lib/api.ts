import { createClient } from "@/lib/supabase/client";
import type {
  CreateSnippetInput,
  UpdateSnippetInput,
  Snippet,
  Profile,
  SnippetShare,
  Tag,
} from "@/types";

function getSupabase() {
  return createClient();
}

// ─── Auth ────────────────────────────────────────────────────────

export async function signUp(
  email: string,
  password: string,
  displayName: string,
  username: string,
) {
  const supabase = getSupabase();
  let result;
  try {
    result = await supabase.auth.signUp({
      email,
      password,
      options: {
        data: { display_name: displayName, username },
      },
    });
  } catch (err) {
    if (err instanceof TypeError) {
      throw new Error(
        "Unable to connect to the server. Check your internet connection or verify your Supabase project is active.",
      );
    }
    throw err;
  }
  const { data, error } = result;
  if (error) throw error;
  return data;
}

export async function signIn(email: string, password: string) {
  const supabase = getSupabase();
  let result;
  try {
    result = await supabase.auth.signInWithPassword({
      email,
      password,
    });
  } catch (err) {
    if (err instanceof TypeError) {
      throw new Error(
        "Unable to connect to the server. Check your internet connection or verify your Supabase project is active.",
      );
    }
    throw err;
  }
  const { data, error } = result;
  if (error) throw error;
  return data;
}

export async function signOut() {
  const supabase = getSupabase();
  const { error } = await supabase.auth.signOut();
  if (error) throw error;
}

export async function getSession() {
  const supabase = getSupabase();
  const {
    data: { session },
    error,
  } = await supabase.auth.getSession();
  if (error) throw error;
  return session;
}

export async function getUser() {
  const supabase = getSupabase();
  const {
    data: { user },
    error,
  } = await supabase.auth.getUser();
  if (error) throw error;
  return user;
}

// ─── Profiles ────────────────────────────────────────────────────

export async function getProfile(userId: string): Promise<Profile | null> {
  const supabase = getSupabase();
  const { data, error } = await supabase
    .from("profiles")
    .select("*")
    .eq("id", userId)
    .single();
  if (error) {
    if (error.code === "PGRST116") return null;
    throw error;
  }
  return data;
}

export async function getProfileByUsername(
  username: string,
): Promise<Profile | null> {
  const supabase = getSupabase();
  const { data, error } = await supabase
    .from("profiles")
    .select("*")
    .eq("username", username)
    .single();
  if (error) {
    if (error.code === "PGRST116") return null;
    throw error;
  }
  return data;
}

// ─── Snippets ────────────────────────────────────────────────────

export async function getUserSnippets(userId: string): Promise<Snippet[]> {
  const supabase = getSupabase();
  const { data, error } = await supabase
    .from("snippets")
    .select(
      `
      *,
      snippet_tags(tag_id, tags(id, name))
    `,
    )
    .eq("user_id", userId)
    .order("updated_at", { ascending: false });
  if (error) throw error;
  return (data ?? []).map(normalizeSnippetTags);
}

export async function getSnippetById(id: string): Promise<Snippet | null> {
  const supabase = getSupabase();
  const { data, error } = await supabase
    .from("snippets")
    .select(
      `
      *,
      profiles(display_name, username),
      snippet_tags(tag_id, tags(id, name))
    `,
    )
    .eq("id", id)
    .single();
  if (error) {
    if (error.code === "PGRST116") return null;
    throw error;
  }
  return normalizeSnippetTags(data);
}

export async function getPublicSnippetsByUser(
  userId: string,
): Promise<Snippet[]> {
  const supabase = getSupabase();
  const { data, error } = await supabase
    .from("snippets")
    .select(
      `
      *,
      snippet_tags(tag_id, tags(id, name))
    `,
    )
    .eq("user_id", userId)
    .eq("is_public", true)
    .order("created_at", { ascending: false });
  if (error) throw error;
  return (data ?? []).map(normalizeSnippetTags);
}

export async function createSnippet(
  input: CreateSnippetInput,
  userId: string,
): Promise<Snippet> {
  const supabase = getSupabase();
  const { tags, ...snippetData } = input;

  const { data: snippet, error } = await supabase
    .from("snippets")
    .insert({
      title: snippetData.title,
      language: snippetData.language,
      description: snippetData.description ?? null,
      code: snippetData.code,
      is_public: snippetData.is_public,
      user_id: userId,
    })
    .select()
    .single();
  if (error) throw error;

  if (tags && tags.length > 0) {
    try {
      await syncSnippetTags(snippet.id, tags);
    } catch (e) {
      console.error("Failed to sync tags:", e);
    }
  }

  return { ...snippet, tags: [] };
}

export async function updateSnippet(
  input: UpdateSnippetInput,
): Promise<Snippet> {
  const supabase = getSupabase();
  const { id, tags, ...snippetData } = input;

  const { data: snippet, error } = await supabase
    .from("snippets")
    .update({ ...snippetData, updated_at: new Date().toISOString() })
    .eq("id", id)
    .select()
    .single();
  if (error) throw error;

  if (tags !== undefined) {
    try {
      await syncSnippetTags(id, tags);
    } catch (e) {
      console.error("Failed to sync tags:", e);
    }
  }

  return { ...snippet, tags: [] };
}

export async function deleteSnippet(id: string): Promise<void> {
  const supabase = getSupabase();
  // Delete snippet_tags first
  const { error: tagErr } = await supabase
    .from("snippet_tags")
    .delete()
    .eq("snippet_id", id);
  if (tagErr) throw tagErr;
  // Delete snippet_shares
  const { error: shareErr } = await supabase
    .from("snippet_shares")
    .delete()
    .eq("snippet_id", id);
  if (shareErr) throw shareErr;
  // Delete snippet
  const { error } = await supabase.from("snippets").delete().eq("id", id);
  if (error) throw error;
}

// ─── Tags ────────────────────────────────────────────────────────

async function syncSnippetTags(
  snippetId: string,
  tagNames: string[],
): Promise<void> {
  const supabase = getSupabase();
  // Delete existing
  const { error: delErr } = await supabase
    .from("snippet_tags")
    .delete()
    .eq("snippet_id", snippetId);
  if (delErr) throw delErr;

  if (tagNames.length === 0) return;

  // Upsert tags
  const { data: existingTags, error: fetchErr } = await supabase
    .from("tags")
    .select("id, name")
    .in("name", tagNames);
  if (fetchErr) throw fetchErr;

  const existingNames = new Set(
    (existingTags ?? []).map((tag: Pick<Tag, "name">) => tag.name),
  );
  const newTagNames = tagNames.filter((n) => !existingNames.has(n));

  let allTags: Tag[] = existingTags ?? [];

  if (newTagNames.length > 0) {
    const { data: insertedTags, error: insertErr } = await supabase
      .from("tags")
      .insert(newTagNames.map((name) => ({ name })))
      .select("id, name");
    if (insertErr) throw insertErr;
    allTags = [...allTags, ...(insertedTags ?? [])];
  }

  // Insert snippet_tags
  const snippetTags = allTags
    .filter((t) => tagNames.includes(t.name))
    .map((t) => ({ snippet_id: snippetId, tag_id: t.id }));

  if (snippetTags.length > 0) {
    const { error: linkErr } = await supabase
      .from("snippet_tags")
      .insert(snippetTags);
    if (linkErr) throw linkErr;
  }
}

// ─── Shares ──────────────────────────────────────────────────────

export async function getSnippetShares(
  snippetId: string,
): Promise<SnippetShare[]> {
  const supabase = getSupabase();
  const { data, error } = await supabase
    .from("snippet_shares")
    .select("*, profiles:shared_with(id, display_name, username)")
    .eq("snippet_id", snippetId);
  if (error) throw error;
  return data ?? [];
}

export async function addShare(
  snippetId: string,
  email: string,
): Promise<SnippetShare> {
  const supabase = getSupabase();
  // Look up user by email via profiles — we need a server function or workaround
  // Since we can't query auth.users from client, we'll use a profiles lookup
  // The user's email won't be in profiles, so we need an RPC call
  const { data: profile, error: profileError } = await supabase.rpc(
    "get_profile_by_email",
    { lookup_email: email },
  );
  if (
    profileError ||
    !profile ||
    (Array.isArray(profile) && profile.length === 0)
  ) {
    throw new Error("No account found with that email");
  }

  const targetProfile = Array.isArray(profile) ? profile[0] : profile;

  const { data, error } = await supabase
    .from("snippet_shares")
    .insert({ snippet_id: snippetId, shared_with: targetProfile.id })
    .select("*, profiles:shared_with(id, display_name, username)")
    .single();
  if (error) throw error;
  return data;
}

export async function removeShare(shareId: string): Promise<void> {
  const supabase = getSupabase();
  const { error } = await supabase
    .from("snippet_shares")
    .delete()
    .eq("id", shareId);
  if (error) throw error;
}

// ─── Helpers ─────────────────────────────────────────────────────

// eslint-disable-next-line @typescript-eslint/no-explicit-any
function normalizeSnippetTags(row: any): Snippet {
  const { snippet_tags, ...rest } = row;
  const tags: Tag[] = (snippet_tags ?? [])
    // eslint-disable-next-line @typescript-eslint/no-explicit-any
    .map((st: any) => st.tags)
    .filter(Boolean);
  return { ...rest, tags };
}
