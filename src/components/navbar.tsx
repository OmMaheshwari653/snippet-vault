"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { Code2, LogOut } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuTrigger,
} from "@/components/ui/dropdown-menu";
import { useAuth } from "@/hooks/use-auth";
import { signOut } from "@/lib/api";

export function Navbar() {
  const { user, profile, loading } = useAuth();
  const router = useRouter();

  const handleSignOut = async () => {
    await signOut();
    router.push("/login");
    router.refresh();
  };

  const displayName =
    profile?.display_name ??
    user?.user_metadata?.display_name ??
    user?.email?.split("@")[0] ??
    "Account";
  const username = profile?.username ?? user?.user_metadata?.username ?? null;
  const avatarUrl =
    profile?.avatar_url ?? user?.user_metadata?.avatar_url ?? undefined;

  const initials = displayName
    ? displayName
        .split(" ")
        .map((namePart: string) => namePart[0])
        .join("")
        .toUpperCase()
        .slice(0, 2)
    : "?";

  return (
    <header className="supports-backdrop-filter:bg-background/60 sticky top-0 z-50 w-full border-b bg-background/95 backdrop-blur">
      <div className="container mx-auto flex h-14 items-center justify-between px-4">
        <Link
          href={user ? "/dashboard" : "/"}
          className="flex items-center gap-2 font-semibold"
        >
          <Code2 className="size-5" />
          <span>SnippetVault</span>
        </Link>

        <nav className="flex items-center gap-2">
          {loading ? null : user ? (
            <DropdownMenu>
              <DropdownMenuTrigger asChild>
                <Button variant="ghost" className="relative gap-2">
                  <Avatar className="size-7">
                    <AvatarImage src={avatarUrl} />
                    <AvatarFallback className="text-xs">
                      {initials}
                    </AvatarFallback>
                  </Avatar>
                  <span className="hidden sm:inline-block">{displayName}</span>
                </Button>
              </DropdownMenuTrigger>
              <DropdownMenuContent align="end">
                {username ? (
                  <DropdownMenuItem asChild>
                    <Link href={`/u/${username}`}>Public Profile</Link>
                  </DropdownMenuItem>
                ) : null}
                <DropdownMenuItem onClick={handleSignOut}>
                  <LogOut className="mr-2 size-4" />
                  Log out
                </DropdownMenuItem>
              </DropdownMenuContent>
            </DropdownMenu>
          ) : (
            <>
              <Button variant="ghost" asChild>
                <Link href="/login">Log in</Link>
              </Button>
              <Button asChild>
                <Link href="/signup">Sign up</Link>
              </Button>
            </>
          )}
        </nav>
      </div>
    </header>
  );
}
