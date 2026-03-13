"use client";

import { useState } from "react";
import { Pencil, Trash2, Globe, Lock } from "lucide-react";
import {
  Sheet,
  SheetContent,
  SheetHeader,
  SheetTitle,
} from "@/components/ui/sheet";
import { Button } from "@/components/ui/button";
import { Badge } from "@/components/ui/badge";
import { Separator } from "@/components/ui/separator";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { CodeBlock } from "@/components/code-block";
import { ShareMenu } from "@/components/share-menu";
import { useAuth } from "@/hooks/use-auth";
import { useSnippet, useDeleteSnippet } from "@/hooks/use-queries";
import { useUIStore } from "@/store/ui-store";

export function SnippetDetailPanel() {
  const { user } = useAuth();
  const activeSnippetId = useUIStore((s) => s.activeSnippetId);
  const setActiveSnippetId = useUIStore((s) => s.setActiveSnippetId);
  const setEditingSnippetId = useUIStore((s) => s.setEditingSnippetId);

  const { data: snippet, isLoading } = useSnippet(activeSnippetId);
  const deleteMutation = useDeleteSnippet(user?.id ?? "");

  const [deleteConfirm, setDeleteConfirm] = useState(false);

  const handleEdit = () => {
    if (!snippet) return;
    setActiveSnippetId(null);
    setEditingSnippetId(snippet.id);
  };

  const handleDelete = async () => {
    if (!snippet) return;
    await deleteMutation.mutateAsync(snippet.id);
    setDeleteConfirm(false);
    setActiveSnippetId(null);
  };

  const formatDate = (dateStr: string) => {
    return new Date(dateStr).toLocaleDateString("en-US", {
      year: "numeric",
      month: "short",
      day: "numeric",
      hour: "2-digit",
      minute: "2-digit",
    });
  };

  return (
    <>
      <Sheet
        open={!!activeSnippetId}
        onOpenChange={(open) => !open && setActiveSnippetId(null)}
      >
        <SheetContent className="w-full sm:max-w-xl overflow-auto">
          {isLoading ? (
            <div className="flex items-center justify-center h-full">
              <SheetHeader className="sr-only">
                <SheetTitle>Loading snippet</SheetTitle>
              </SheetHeader>
              <p className="text-muted-foreground">Loading…</p>
            </div>
          ) : snippet ? (
            <>
              <SheetHeader>
                <div className="flex items-start gap-2 pr-8">
                  <SheetTitle className="text-lg leading-tight flex-1 min-w-0">
                    {snippet.title}
                  </SheetTitle>
                  <div className="flex items-center gap-1.5 shrink-0">
                    <Badge variant="secondary">{snippet.language}</Badge>
                    {snippet.is_public ? (
                      <Badge
                        variant="outline"
                        className="text-green-600 border-green-600/30"
                      >
                        <Globe className="size-3 mr-1" />
                        Public
                      </Badge>
                    ) : (
                      <Badge variant="outline">
                        <Lock className="size-3 mr-1" />
                        Private
                      </Badge>
                    )}
                  </div>
                </div>
              </SheetHeader>

              <div className="mt-4 space-y-4 px-1">
                {snippet.description && (
                  <p className="text-sm text-muted-foreground">
                    {snippet.description}
                  </p>
                )}

                <CodeBlock code={snippet.code} language={snippet.language} />

                {snippet.tags && snippet.tags.length > 0 && (
                  <div className="flex flex-wrap gap-1">
                    {snippet.tags.map((tag) => (
                      <Badge key={tag.id} variant="outline" className="text-xs">
                        {tag.name}
                      </Badge>
                    ))}
                  </div>
                )}

                <div className="text-xs text-muted-foreground space-y-0.5">
                  <p>Created: {formatDate(snippet.created_at)}</p>
                  <p>Updated: {formatDate(snippet.updated_at)}</p>
                </div>

                <Separator />

                <div className="flex items-center gap-2 flex-wrap">
                  <Button variant="outline" size="sm" onClick={handleEdit}>
                    <Pencil className="size-4 mr-1" />
                    Edit
                  </Button>
                  <Button
                    variant="destructive"
                    size="sm"
                    onClick={() => setDeleteConfirm(true)}
                  >
                    <Trash2 className="size-4 mr-1" />
                    Delete
                  </Button>
                  <ShareMenu snippet={snippet} />
                </div>
              </div>
            </>
          ) : (
            <div className="flex items-center justify-center h-full">
              <SheetHeader className="sr-only">
                <SheetTitle>Snippet not found</SheetTitle>
              </SheetHeader>
              <p className="text-muted-foreground">Snippet not found</p>
            </div>
          )}
        </SheetContent>
      </Sheet>

      {/* Delete confirmation dialog */}
      <Dialog open={deleteConfirm} onOpenChange={setDeleteConfirm}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>Delete Snippet</DialogTitle>
            <DialogDescription>
              Are you sure you want to delete &quot;{snippet?.title}&quot;? This
              action cannot be undone.
            </DialogDescription>
          </DialogHeader>
          <DialogFooter>
            <Button variant="outline" onClick={() => setDeleteConfirm(false)}>
              Cancel
            </Button>
            <Button
              variant="destructive"
              onClick={handleDelete}
              disabled={deleteMutation.isPending}
            >
              {deleteMutation.isPending ? "Deleting…" : "Delete"}
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>
    </>
  );
}
