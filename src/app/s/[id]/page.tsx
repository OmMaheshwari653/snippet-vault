import { notFound } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { CodeBlock } from "@/components/code-block";
import { Badge } from "@/components/ui/badge";
import { Navbar } from "@/components/navbar";
import Link from "next/link";
import { Code2 } from "lucide-react";

interface PageProps {
  params: Promise<{ id: string }>;
}

export default async function PublicSnippetPage({ params }: PageProps) {
  const { id } = await params;
  const supabase = await createClient();

  // Check if user is authenticated (owner check)
  const {
    data: { user },
  } = await supabase.auth.getUser();

  // Fetch the snippet
  const { data: snippet, error } = await supabase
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

  if (error || !snippet) {
    notFound();
  }

  // If snippet is private, check access
  if (!snippet.is_public) {
    let hasAccess = false;

    // Owner can view
    if (user && snippet.user_id === user.id) {
      hasAccess = true;
    }

    // Check if shared with user
    if (user && !hasAccess) {
      const { data: share } = await supabase
        .from("snippet_shares")
        .select("id")
        .eq("snippet_id", id)
        .eq("shared_with", user.id)
        .limit(1)
        .single();
      if (share) hasAccess = true;
    }

    if (!hasAccess) {
      notFound();
    }
  }

  // Normalize tags
  const tags = (snippet.snippet_tags ?? [])
    // eslint-disable-next-line @typescript-eslint/no-explicit-any
    .map((st: any) => st.tags)
    .filter(Boolean);

  return (
    <div className="min-h-screen bg-background">
      <Navbar />
      <main className="container mx-auto px-4 py-8 max-w-3xl space-y-6">
        <div className="space-y-2">
          <div className="flex items-center gap-2 flex-wrap">
            <h1 className="text-2xl font-bold">{snippet.title}</h1>
            <Badge variant="secondary">{snippet.language}</Badge>
          </div>
          {snippet.profiles && (
            <p className="text-sm text-muted-foreground">
              by{" "}
              <Link
                href={`/u/${snippet.profiles.username}`}
                className="font-medium text-primary hover:underline"
              >
                {snippet.profiles.display_name}
              </Link>
            </p>
          )}
          {snippet.description && (
            <p className="text-muted-foreground">{snippet.description}</p>
          )}
        </div>

        <CodeBlock code={snippet.code} language={snippet.language} />

        {tags.length > 0 && (
          <div className="flex flex-wrap gap-1.5">
            {tags.map((tag: { id: string; name: string }) => (
              <Badge key={tag.id} variant="outline">
                {tag.name}
              </Badge>
            ))}
          </div>
        )}

        <p className="text-xs text-muted-foreground">
          Created{" "}
          {new Date(snippet.created_at).toLocaleDateString("en-US", {
            year: "numeric",
            month: "long",
            day: "numeric",
          })}
        </p>

        <div className="border-t pt-6 flex items-center gap-2 text-sm text-muted-foreground">
          <Code2 className="size-4" />
          <span>Shared via SnippetVault</span>
        </div>
      </main>
    </div>
  );
}
