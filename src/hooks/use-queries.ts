import { useQuery, useMutation, useQueryClient } from "@tanstack/react-query";
import {
  getUserSnippets,
  getSnippetById,
  createSnippet,
  updateSnippet,
  deleteSnippet,
  getSnippetShares,
  addShare,
  removeShare,
  getProfile,
} from "@/lib/api";
import type { CreateSnippetInput, UpdateSnippetInput, Snippet } from "@/types";
import { toast } from "sonner";

// ─── Snippets ────────────────────────────────────────────────────

export function useSnippets(userId: string | undefined) {
  return useQuery({
    queryKey: ["snippets", userId],
    queryFn: () => getUserSnippets(userId!),
    enabled: !!userId,
    staleTime: 60_000,
  });
}

export function useSnippet(id: string | null) {
  return useQuery({
    queryKey: ["snippet", id],
    queryFn: () => getSnippetById(id!),
    enabled: !!id,
  });
}

export function useCreateSnippet(userId: string) {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: (input: CreateSnippetInput) => createSnippet(input, userId),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ["snippets", userId] });
      toast.success("Snippet created!");
    },
    onError: (error: Error) => {
      toast.error(error.message || "Failed to create snippet");
    },
  });
}

export function useUpdateSnippet(userId: string) {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: (input: UpdateSnippetInput) => updateSnippet(input),
    onSuccess: (data) => {
      queryClient.invalidateQueries({ queryKey: ["snippets", userId] });
      queryClient.invalidateQueries({ queryKey: ["snippet", data.id] });
      toast.success("Snippet updated!");
    },
    onError: (error: Error) => {
      toast.error(error.message || "Failed to update snippet");
    },
  });
}

export function useDeleteSnippet(userId: string) {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: (id: string) => deleteSnippet(id),
    onMutate: async (id: string) => {
      await queryClient.cancelQueries({ queryKey: ["snippets", userId] });
      const previous = queryClient.getQueryData<Snippet[]>([
        "snippets",
        userId,
      ]);
      queryClient.setQueryData<Snippet[]>(["snippets", userId], (old) =>
        (old ?? []).filter((s) => s.id !== id),
      );
      return { previous };
    },
    onError: (_err, _id, context) => {
      queryClient.setQueryData(["snippets", userId], context?.previous);
      toast.error("Failed to delete snippet", {
        action: { label: "Retry", onClick: () => {} },
      });
    },
    onSettled: () => {
      queryClient.invalidateQueries({ queryKey: ["snippets", userId] });
    },
    onSuccess: () => {
      toast.success("Snippet deleted");
    },
  });
}

// ─── Shares ──────────────────────────────────────────────────────

export function useShares(snippetId: string | null) {
  return useQuery({
    queryKey: ["shares", snippetId],
    queryFn: () => getSnippetShares(snippetId!),
    enabled: !!snippetId,
  });
}

export function useAddShare(snippetId: string) {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: (email: string) => addShare(snippetId, email),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ["shares", snippetId] });
      toast.success("Snippet shared!");
    },
    onError: (error: Error) => {
      toast.error(error.message || "Failed to share snippet");
    },
  });
}

export function useRemoveShare(snippetId: string) {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: (shareId: string) => removeShare(shareId),
    onSettled: () => {
      queryClient.invalidateQueries({ queryKey: ["shares", snippetId] });
    },
    onSuccess: () => {
      toast.success("Share removed");
    },
    onError: (error: Error) => {
      toast.error(error.message || "Failed to remove share");
    },
  });
}

// ─── Profile ─────────────────────────────────────────────────────

export function useProfile(userId: string | undefined) {
  return useQuery({
    queryKey: ["profile", userId],
    queryFn: () => getProfile(userId!),
    enabled: !!userId,
  });
}
