"use client";

import { Badge } from "@/components/ui/badge";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { CodeBlock } from "@/components/code-block";
import { Globe, Lock } from "lucide-react";
import type { Snippet } from "@/types";
import { useUIStore } from "@/store/ui-store";

interface SnippetCardProps {
  snippet: Snippet;
}

export function SnippetCard({ snippet }: SnippetCardProps) {
  const setActiveSnippetId = useUIStore((s) => s.setActiveSnippetId);

  return (
    <Card
      className="cursor-pointer hover:shadow-md transition-shadow"
      onClick={() => setActiveSnippetId(snippet.id)}
    >
      <CardHeader className="pb-2">
        <div className="flex items-start justify-between gap-2">
          <CardTitle className="text-sm font-medium leading-tight line-clamp-1">
            {snippet.title}
          </CardTitle>
          <div className="flex items-center gap-1.5 shrink-0">
            <Badge variant="secondary" className="text-xs">
              {snippet.language}
            </Badge>
            {snippet.is_public ? (
              <Globe className="size-3.5 text-green-600" />
            ) : (
              <Lock className="size-3.5 text-muted-foreground" />
            )}
          </div>
        </div>
      </CardHeader>
      <CardContent className="space-y-2">
        <CodeBlock
          code={snippet.code}
          language={snippet.language}
          maxLines={3}
          showCopyButton={false}
        />
        {snippet.tags && snippet.tags.length > 0 && (
          <div className="flex flex-wrap gap-1">
            {snippet.tags.map((tag) => (
              <Badge key={tag.id} variant="outline" className="text-xs">
                {tag.name}
              </Badge>
            ))}
          </div>
        )}
      </CardContent>
    </Card>
  );
}
