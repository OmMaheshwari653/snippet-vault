import Link from "next/link";
import { Code2, ArrowRight } from "lucide-react";
import { Button } from "@/components/ui/button";

export default function Home() {
  return (
    <div className="flex min-h-screen flex-col items-center justify-center bg-background px-4">
      <main className="flex max-w-2xl flex-col items-center text-center space-y-8">
        <div className="flex items-center gap-3">
          <Code2 className="size-10" />
          <h1 className="text-4xl font-bold tracking-tight sm:text-5xl">
            SnippetVault
          </h1>
        </div>
        <p className="text-lg text-muted-foreground max-w-md">
          Save, tag, search, and share reusable code snippets. A lightweight,
          focused alternative to GitHub Gists.
        </p>
        <div className="flex gap-3">
          <Button size="lg" asChild>
            <Link href="/signup">
              Get Started
              <ArrowRight className="size-4 ml-1" />
            </Link>
          </Button>
          <Button size="lg" variant="outline" asChild>
            <Link href="/login">Sign In</Link>
          </Button>
        </div>
      </main>
    </div>
  );
}
