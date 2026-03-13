"use client";

import { useMemo, useEffect, useState } from "react";
import { Plus, Search, X } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Badge } from "@/components/ui/badge";
import { Navbar } from "@/components/navbar";
import { SnippetCard } from "@/components/snippet-card";
import { SnippetGridSkeleton } from "@/components/snippet-grid-skeleton";
import { SnippetDetailPanel } from "@/components/snippet-detail-panel";
import { SnippetForm } from "@/components/snippet-form";
import { useAuth } from "@/hooks/use-auth";
import { useSnippets } from "@/hooks/use-queries";
import { useUIStore } from "@/store/ui-store";

export default function DashboardPage() {
  const { user } = useAuth();
  const { data: snippets, isLoading } = useSnippets(user?.id);

  const searchQuery = useUIStore((s) => s.searchQuery);
  const selectedTags = useUIStore((s) => s.selectedTags);
  const setSearchQuery = useUIStore((s) => s.setSearchQuery);
  const toggleTag = useUIStore((s) => s.toggleTag);
  const clearFilters = useUIStore((s) => s.clearFilters);
  const setCreateOpen = useUIStore((s) => s.setCreateOpen);

  // Debounced search
  const [debouncedSearch, setDebouncedSearch] = useState(searchQuery);
  useEffect(() => {
    const timer = setTimeout(() => setDebouncedSearch(searchQuery), 300);
    return () => clearTimeout(timer);
  }, [searchQuery]);

  // All unique tags from snippets
  const allTags = useMemo(() => {
    if (!snippets) return [];
    const tagSet = new Set<string>();
    snippets.forEach((s) => s.tags?.forEach((t) => tagSet.add(t.name)));
    return Array.from(tagSet).sort();
  }, [snippets]);

  // Filtered snippets
  const filtered = useMemo(() => {
    if (!snippets) return [];
    return snippets.filter((snippet) => {
      const matchesSearch =
        !debouncedSearch ||
        snippet.title.toLowerCase().includes(debouncedSearch.toLowerCase()) ||
        snippet.code.toLowerCase().includes(debouncedSearch.toLowerCase()) ||
        snippet.description
          ?.toLowerCase()
          .includes(debouncedSearch.toLowerCase());
      const matchesTags =
        selectedTags.length === 0 ||
        selectedTags.every((tag) => snippet.tags?.some((t) => t.name === tag));
      return matchesSearch && matchesTags;
    });
  }, [snippets, debouncedSearch, selectedTags]);

  const hasFilters = searchQuery || selectedTags.length > 0;

  return (
    <div className="min-h-screen bg-background">
      <Navbar />

      <main className="container mx-auto px-4 py-6 space-y-6">
        {/* Header */}
        <div className="flex items-center justify-between">
          <h1 className="text-2xl font-bold">My Snippets</h1>
          <Button onClick={() => setCreateOpen(true)}>
            <Plus className="size-4 mr-1" />
            New Snippet
          </Button>
        </div>

        {/* Search & Filters */}
        <div className="space-y-3">
          <div className="relative max-w-md">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 size-4 text-muted-foreground" />
            <Input
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              placeholder="Search snippets..."
              className="pl-9"
            />
          </div>
          {allTags.length > 0 && (
            <div className="flex flex-wrap gap-1.5">
              {allTags.map((tag) => (
                <Badge
                  key={tag}
                  variant={selectedTags.includes(tag) ? "default" : "outline"}
                  className="cursor-pointer"
                  onClick={() => toggleTag(tag)}
                >
                  {tag}
                </Badge>
              ))}
            </div>
          )}
        </div>

        {/* Content */}
        {isLoading ? (
          <SnippetGridSkeleton />
        ) : filtered.length > 0 ? (
          <div className="grid grid-cols-1 gap-4 md:grid-cols-2 lg:grid-cols-3">
            {filtered.map((snippet) => (
              <SnippetCard key={snippet.id} snippet={snippet} />
            ))}
          </div>
        ) : hasFilters ? (
          <div className="flex flex-col items-center justify-center py-20 text-center">
            <p className="text-muted-foreground mb-4">
              No snippets match your filters
            </p>
            <Button variant="outline" onClick={clearFilters}>
              <X className="size-4 mr-1" />
              Clear filters
            </Button>
          </div>
        ) : (
          <div className="flex flex-col items-center justify-center py-20 text-center">
            <p className="text-muted-foreground mb-4">
              You haven&apos;t created any snippets yet
            </p>
            <Button onClick={() => setCreateOpen(true)}>
              <Plus className="size-4 mr-1" />
              Create your first snippet
            </Button>
          </div>
        )}
      </main>

      {/* Side panels */}
      <SnippetDetailPanel />
      <SnippetForm />
    </div>
  );
}
