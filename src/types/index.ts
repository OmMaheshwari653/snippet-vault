export interface Profile {
  id: string;
  username: string;
  display_name: string;
  avatar_url: string | null;
  created_at: string;
}

export interface Snippet {
  id: string;
  user_id: string;
  title: string;
  language: string;
  description: string | null;
  code: string;
  is_public: boolean;
  created_at: string;
  updated_at: string;
  tags?: Tag[];
  profiles?: Pick<Profile, "display_name" | "username">;
}

export interface Tag {
  id: string;
  name: string;
}

export interface SnippetTag {
  snippet_id: string;
  tag_id: string;
}

export interface SnippetShare {
  id: string;
  snippet_id: string;
  shared_with: string;
  created_at: string;
  profiles?: Pick<Profile, "display_name" | "username"> & { id: string };
}

export interface CreateSnippetInput {
  title: string;
  language: string;
  description?: string;
  code: string;
  tags: string[];
  is_public: boolean;
}

export interface UpdateSnippetInput extends Partial<CreateSnippetInput> {
  id: string;
}

export const LANGUAGES = [
  "typescript",
  "javascript",
  "python",
  "rust",
  "go",
  "java",
  "c",
  "cpp",
  "csharp",
  "ruby",
  "php",
  "swift",
  "kotlin",
  "html",
  "css",
  "sql",
  "bash",
  "json",
  "yaml",
  "markdown",
] as const;

export type Language = (typeof LANGUAGES)[number];
