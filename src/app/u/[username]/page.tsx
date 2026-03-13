import { notFound } from "next/navigation";
import Link from "next/link";
import { createClient } from "@/lib/supabase/server";
import { Badge } from "@/components/ui/badge";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Navbar } from "@/components/navbar";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import { Code2 } from "lucide-react";
import type { Tag } from "@/types";

interface PageProps {
  params: Promise<{ username: string }>;
}

export const revalidate = 60; // ISR: revalidate every 60s

export default async function PublicProfilePage({ params }: PageProps) {
  const { username } = await params;
  const supabase = await createClient();

  // Fetch profile
  const { data: profile, error: profileError } = await supabase
    .from("profiles")
    .select("*")
    .eq("username", username)
    .single();

  if (profileError || !profile) {
    notFound();
  }

  // Fetch public snippets
  const { data: snippets } = await supabase
    .from("snippets")
    .select(
      `
      *,
      snippet_tags(tag_id, tags(id, name))
    `,
    )
    .eq("user_id", profile.id)
    .eq("is_public", true)
    .order("created_at", { ascending: false });

  const publicSnippets = (snippets ?? []).map((s) => {
    // eslint-disable-next-line @typescript-eslint/no-explicit-any
    const tags = (s.snippet_tags ?? [])
      .map((st: any) => st.tags)
      .filter(Boolean);
    return { ...s, tags };
  });

  const initials = profile.display_name
    .split(" ")
    .map((n: string) => n[0])
    .join("")
    .toUpperCase()
    .slice(0, 2);

  return (
    <div className="min-h-screen bg-background">
      <Navbar />
      <main className="container mx-auto px-4 py-8 max-w-4xl space-y-8">
        {/* Profile header */}
        <div className="flex items-center gap-4">
          <Avatar className="size-16">
            <AvatarImage src={profile.avatar_url ?? undefined} />
            <AvatarFallback className="text-lg">{initials}</AvatarFallback>
          </Avatar>
          <div>
            <h1 className="text-2xl font-bold">{profile.display_name}</h1>
            <p className="text-muted-foreground">@{profile.username}</p>
            <p className="text-sm text-muted-foreground mt-1">
              {publicSnippets.length} public snippet
              {publicSnippets.length !== 1 ? "s" : ""}
            </p>
          </div>
        </div>

        {/* Snippets grid */}
        {publicSnippets.length > 0 ? (
          <div className="grid grid-cols-1 gap-4 md:grid-cols-2 lg:grid-cols-3">
            {publicSnippets.map((snippet) => (
              <Link key={snippet.id} href={`/s/${snippet.id}`}>
                <Card className="hover:shadow-md transition-shadow h-full">
                  <CardHeader className="pb-2">
                    <div className="flex items-start justify-between gap-2">
                      <CardTitle className="text-sm font-medium leading-tight line-clamp-1">
                        {snippet.title}
                      </CardTitle>
                      <Badge variant="secondary" className="text-xs shrink-0">
                        {snippet.language}
                      </Badge>
                    </div>
                  </CardHeader>
                  <CardContent>
                    <pre className="text-xs bg-muted p-2 rounded-md overflow-hidden max-h-16 font-mono">
                      {snippet.code.split("\n").slice(0, 3).join("\n")}
                    </pre>
                    {snippet.tags.length > 0 && (
                      <div className="flex flex-wrap gap-1 mt-2">
                        {snippet.tags.map((tag: Tag) => (
                          <Badge
                            key={tag.id}
                            variant="outline"
                            className="text-xs"
                          >
                            {tag.name}
                          </Badge>
                        ))}
                      </div>
                    )}
                  </CardContent>
                </Card>
              </Link>
            ))}
          </div>
        ) : (
          <div className="flex flex-col items-center justify-center py-20 text-center">
            <Code2 className="size-12 text-muted-foreground mb-4" />
            <p className="text-lg text-muted-foreground">
              No public snippets yet
            </p>
          </div>
        )}
      </main>
    </div>
  );
}
