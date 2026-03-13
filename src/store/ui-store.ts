import { create } from "zustand";

interface UIState {
  activeSnippetId: string | null;
  isShareMenuOpen: boolean;
  searchQuery: string;
  selectedTags: string[];
  isCreateOpen: boolean;
  editingSnippetId: string | null;

  setActiveSnippetId: (id: string | null) => void;
  setShareMenuOpen: (open: boolean) => void;
  setSearchQuery: (query: string) => void;
  setSelectedTags: (tags: string[]) => void;
  toggleTag: (tag: string) => void;
  clearFilters: () => void;
  setCreateOpen: (open: boolean) => void;
  setEditingSnippetId: (id: string | null) => void;
}

export const useUIStore = create<UIState>((set) => ({
  activeSnippetId: null,
  isShareMenuOpen: false,
  searchQuery: "",
  selectedTags: [],
  isCreateOpen: false,
  editingSnippetId: null,

  setActiveSnippetId: (id) => set({ activeSnippetId: id }),
  setShareMenuOpen: (open) => set({ isShareMenuOpen: open }),
  setSearchQuery: (query) => set({ searchQuery: query }),
  setSelectedTags: (tags) => set({ selectedTags: tags }),
  toggleTag: (tag) =>
    set((state) => ({
      selectedTags: state.selectedTags.includes(tag)
        ? state.selectedTags.filter((t) => t !== tag)
        : [...state.selectedTags, tag],
    })),
  clearFilters: () => set({ searchQuery: "", selectedTags: [] }),
  setCreateOpen: (open) => set({ isCreateOpen: open }),
  setEditingSnippetId: (id) => set({ editingSnippetId: id }),
}));
