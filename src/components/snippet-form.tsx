"use client";

import { useState, useEffect } from "react";
import { X } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Textarea } from "@/components/ui/textarea";
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select";
import { Switch } from "@/components/ui/switch";
import { Badge } from "@/components/ui/badge";
import {
  Sheet,
  SheetContent,
  SheetHeader,
  SheetTitle,
} from "@/components/ui/sheet";
import { useAuth } from "@/hooks/use-auth";
import {
  useCreateSnippet,
  useUpdateSnippet,
  useSnippet,
} from "@/hooks/use-queries";
import { useUIStore } from "@/store/ui-store";
import { LANGUAGES } from "@/types";
import type { CreateSnippetInput } from "@/types";

export function SnippetForm() {
  const { user } = useAuth();
  const isCreateOpen = useUIStore((s) => s.isCreateOpen);
  const editingSnippetId = useUIStore((s) => s.editingSnippetId);
  const setCreateOpen = useUIStore((s) => s.setCreateOpen);
  const setEditingSnippetId = useUIStore((s) => s.setEditingSnippetId);

  const isOpen = isCreateOpen || !!editingSnippetId;
  const isEditing = !!editingSnippetId;

  const { data: existingSnippet } = useSnippet(editingSnippetId);
  const createMutation = useCreateSnippet(user?.id ?? "");
  const updateMutation = useUpdateSnippet(user?.id ?? "");

  const [title, setTitle] = useState("");
  const [language, setLanguage] = useState("");
  const [description, setDescription] = useState("");
  const [code, setCode] = useState("");
  const [isPublic, setIsPublic] = useState(false);
  const [tags, setTags] = useState<string[]>([]);
  const [tagInput, setTagInput] = useState("");
  const [errors, setErrors] = useState<Record<string, string>>({});

  // Pre-fill when editing
  useEffect(() => {
    if (isEditing && existingSnippet) {
      setTitle(existingSnippet.title);
      setLanguage(existingSnippet.language);
      setDescription(existingSnippet.description ?? "");
      setCode(existingSnippet.code);
      setIsPublic(existingSnippet.is_public);
      setTags(existingSnippet.tags?.map((t) => t.name) ?? []);
    }
  }, [isEditing, existingSnippet]);

  // Reset on close
  useEffect(() => {
    if (!isOpen) {
      setTitle("");
      setLanguage("");
      setDescription("");
      setCode("");
      setIsPublic(false);
      setTags([]);
      setTagInput("");
      setErrors({});
    }
  }, [isOpen]);

  const validate = () => {
    const errs: Record<string, string> = {};
    if (!title.trim()) errs.title = "Title is required";
    if (!language) errs.language = "Language is required";
    if (!code.trim()) errs.code = "Code is required";
    return errs;
  };

  const handleAddTag = (e: React.KeyboardEvent<HTMLInputElement>) => {
    if (e.key === "Enter" || e.key === ",") {
      e.preventDefault();
      const tag = tagInput.trim().toLowerCase();
      if (tag && !tags.includes(tag)) {
        setTags([...tags, tag]);
      }
      setTagInput("");
    }
  };

  const handleRemoveTag = (tag: string) => {
    setTags(tags.filter((t) => t !== tag));
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    const errs = validate();
    setErrors(errs);
    if (Object.keys(errs).length > 0) return;

    const input: CreateSnippetInput = {
      title: title.trim(),
      language,
      description: description.trim() || undefined,
      code,
      tags,
      is_public: isPublic,
    };

    try {
      if (isEditing && editingSnippetId) {
        await updateMutation.mutateAsync({ id: editingSnippetId, ...input });
      } else {
        await createMutation.mutateAsync(input);
      }
      handleClose();
    } catch {
      // Error handled by mutation
    }
  };

  const handleClose = () => {
    setCreateOpen(false);
    setEditingSnippetId(null);
  };

  const isPending = createMutation.isPending || updateMutation.isPending;

  return (
    <Sheet open={isOpen} onOpenChange={(open) => !open && handleClose()}>
      <SheetContent className="w-full sm:max-w-lg overflow-auto">
        <SheetHeader>
          <SheetTitle>{isEditing ? "Edit Snippet" : "New Snippet"}</SheetTitle>
        </SheetHeader>
        <form onSubmit={handleSubmit} className="space-y-4 mt-4 px-1">
          <div className="space-y-2">
            <Label htmlFor="title">Title *</Label>
            <Input
              id="title"
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="My awesome snippet"
              aria-invalid={!!errors.title}
            />
            {errors.title && (
              <p className="text-xs text-destructive">{errors.title}</p>
            )}
          </div>

          <div className="space-y-2">
            <Label htmlFor="language">Language *</Label>
            <Select value={language} onValueChange={setLanguage}>
              <SelectTrigger id="language" aria-invalid={!!errors.language}>
                <SelectValue placeholder="Select language" />
              </SelectTrigger>
              <SelectContent>
                {LANGUAGES.map((lang) => (
                  <SelectItem key={lang} value={lang}>
                    {lang}
                  </SelectItem>
                ))}
              </SelectContent>
            </Select>
            {errors.language && (
              <p className="text-xs text-destructive">{errors.language}</p>
            )}
          </div>

          <div className="space-y-2">
            <Label htmlFor="description">Description</Label>
            <Textarea
              id="description"
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              placeholder="What does this snippet do?"
              rows={2}
            />
          </div>

          <div className="space-y-2">
            <Label htmlFor="code">Code *</Label>
            <Textarea
              id="code"
              value={code}
              onChange={(e) => setCode(e.target.value)}
              placeholder="Paste your code here..."
              rows={10}
              className="font-mono text-sm"
              aria-invalid={!!errors.code}
            />
            {errors.code && (
              <p className="text-xs text-destructive">{errors.code}</p>
            )}
          </div>

          <div className="space-y-2">
            <Label htmlFor="tags">Tags</Label>
            <Input
              id="tags"
              value={tagInput}
              onChange={(e) => setTagInput(e.target.value)}
              onKeyDown={handleAddTag}
              placeholder="Type a tag and press Enter"
            />
            {tags.length > 0 && (
              <div className="flex flex-wrap gap-1 mt-1">
                {tags.map((tag) => (
                  <Badge
                    key={tag}
                    variant="secondary"
                    className="gap-1 cursor-pointer"
                    onClick={() => handleRemoveTag(tag)}
                  >
                    {tag}
                    <X className="size-3" />
                  </Badge>
                ))}
              </div>
            )}
          </div>

          <div className="flex items-center justify-between">
            <Label htmlFor="visibility">Public</Label>
            <Switch
              id="visibility"
              checked={isPublic}
              onCheckedChange={setIsPublic}
            />
          </div>

          <div className="flex gap-2 pt-2">
            <Button
              type="button"
              variant="outline"
              className="flex-1"
              onClick={handleClose}
            >
              Cancel
            </Button>
            <Button type="submit" className="flex-1" disabled={isPending}>
              {isPending
                ? "Saving…"
                : isEditing
                  ? "Update Snippet"
                  : "Create Snippet"}
            </Button>
          </div>
        </form>
      </SheetContent>
    </Sheet>
  );
}
