# SnippetVault

SnippetVault is a lightweight code snippet manager built with Next.js and Supabase. It lets users save reusable code snippets, organize them with tags, search through them quickly, and share them either publicly or with specific users.

## What this project does

SnippetVault is designed as a focused alternative to tools like GitHub Gist for personal and team snippet storage.

Main capabilities:

- Sign up and sign in with Supabase Auth
- Create, edit, and delete code snippets
- Add tags to organize snippets
- Filter snippets by search text and tags
- Mark snippets as public or private
- Share snippets with specific users by email
- Open public snippet pages through shareable links
- View public profile pages for users
- Export snippets as images

## Tech stack

- Next.js 16 with App Router
- React 19
- TypeScript
- Tailwind CSS v4
- Supabase for authentication and database
- TanStack Query for data fetching and mutations
- Zustand for UI state
- shadcn/ui and Radix UI components

## Prerequisites

Before running the project, make sure you have:

- Node.js 20 or later
- npm, pnpm, yarn, or bun
- A Supabase project

## Environment variables

Create a `.env.local` file in the project root and add the following values:

```env
NEXT_PUBLIC_SUPABASE_URL=your_supabase_project_url
NEXT_PUBLIC_SUPABASE_ANON_KEY=your_supabase_anon_key
```

You can find both values in your Supabase project settings under API.

## Setup instructions

### 1. Install dependencies

```bash
npm install
```

### 2. Configure Supabase

Create `.env.local` and add your Supabase URL and anon key.

### 3. Set up the database

Open the Supabase SQL Editor and run one of the following:

Recommended for a clean setup:

- Run `supabase/schema.sql`

If you are fixing an existing broken or partial setup:

- Run `supabase/fix-rls-recursion.sql`

What these scripts create:

- `profiles`
- `snippets`
- `tags`
- `snippet_tags`
- `snippet_shares`
- Row Level Security policies
- helper SQL functions
- auto-create profile trigger for new users

### 4. Optional: seed sample data

If you want demo snippets in the database:

1. Start the app
2. Create at least one user account through the UI
3. Run `supabase/seed.sql` in the Supabase SQL Editor

Notes:

- `seed.sql` auto-detects existing users from `auth.users`
- `reset-seed.sql` clears seeded snippets, tags, and shares without deleting users

### 5. Start the development server

```bash
npm run dev
```

Then open `http://localhost:3000` in your browser.

## Available scripts

```bash
npm run dev
npm run build
npm run start
npm run lint
```

## Main routes

- `/` landing page
- `/signup` user registration
- `/login` user sign in
- `/dashboard` authenticated user dashboard
- `/s/[id]` public or shared snippet page
- `/u/[username]` public user profile page

## How sharing works

- Public snippets can be opened through a direct URL
- Private snippets stay hidden unless the owner shares them with a specific user
- Shared access is stored in the `snippet_shares` table
- Public profiles show only snippets marked as public

## Project structure

```text
src/
	app/            Next.js app routes
	components/     UI and feature components
	hooks/          auth and data hooks
	lib/            API and Supabase clients
	store/          Zustand UI state
	types/          shared TypeScript types
supabase/
	schema.sql              initial schema and policies
	fix-rls-recursion.sql   safe repair script for RLS and helpers
	seed.sql                sample data
	reset-seed.sql          clears seeded data
```

## Development notes

- Authentication and data access are powered by Supabase
- Public/private access is enforced with Row Level Security policies
- User profiles are created automatically after signup through a database trigger
- The dashboard supports search and tag-based filtering

## Troubleshooting

### App loads but auth or data requests fail

Check that:

- `.env.local` exists
- `NEXT_PUBLIC_SUPABASE_URL` is correct
- `NEXT_PUBLIC_SUPABASE_ANON_KEY` is correct
- your Supabase project is active

### Sharing or visibility rules do not work correctly

Run:

- `supabase/fix-rls-recursion.sql`

This script recreates the helper functions and RLS policies used for public, owner, and shared snippet access.

## Future improvements

Possible next steps for the project:

- add syntax-aware snippet search
- support folders or collections
- add snippet favorites
- add collaborative editing
- add deployment instructions for Vercel
