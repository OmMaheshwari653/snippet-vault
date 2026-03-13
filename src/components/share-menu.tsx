"use client";

import { useState, useRef, useCallback } from "react";
import { toPng } from "html-to-image";
import { toast } from "sonner";
import {
  Copy,
  Check,
  Link2,
  ImageDown,
  Share2,
  Mail,
  X,
  Loader2,
} from "lucide-react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Separator } from "@/components/ui/separator";
import {
  Popover,
  PopoverContent,
  PopoverTrigger,
} from "@/components/ui/popover";
import { Badge } from "@/components/ui/badge";
import { useAuth } from "@/hooks/use-auth";
import { useShares, useAddShare, useRemoveShare } from "@/hooks/use-queries";
import { useUIStore } from "@/store/ui-store";
import type { Snippet } from "@/types";

interface ShareMenuProps {
  snippet: Snippet;
}

export function ShareMenu({ snippet }: ShareMenuProps) {
  const { user } = useAuth();
  const isShareMenuOpen = useUIStore((s) => s.isShareMenuOpen);
  const setShareMenuOpen = useUIStore((s) => s.setShareMenuOpen);

  const { data: shares } = useShares(snippet.id);
  const addShareMutation = useAddShare(snippet.id);
  const removeShareMutation = useRemoveShare(snippet.id);

  const [email, setEmail] = useState("");
  const [linkCopied, setLinkCopied] = useState(false);
  const [exporting, setExporting] = useState(false);
  const exportRef = useRef<HTMLDivElement>(null);

  const publicUrl =
    typeof window !== "undefined"
      ? `${window.location.origin}/s/${snippet.id}`
      : `/s/${snippet.id}`;

  const handleCopyLink = useCallback(async () => {
    try {
      await navigator.clipboard.writeText(publicUrl);
    } catch {
      const textarea = document.createElement("textarea");
      textarea.value = publicUrl;
      textarea.style.position = "fixed";
      textarea.style.opacity = "0";
      document.body.appendChild(textarea);
      textarea.select();
      document.execCommand("copy");
      document.body.removeChild(textarea);
    }
    setLinkCopied(true);
    setTimeout(() => setLinkCopied(false), 2000);
  }, [publicUrl]);

  const handleShare = async (e: React.FormEvent) => {
    e.preventDefault();
    const trimmedEmail = email.trim();
    if (!trimmedEmail) return;

    if (user?.email === trimmedEmail) {
      toast.error("You cannot share a snippet with yourself");
      return;
    }

    try {
      await addShareMutation.mutateAsync(trimmedEmail);
      setEmail("");
    } catch {
      // Error handled by mutation toast
    }
  };

  const handleExportImage = async () => {
    if (!exportRef.current) return;
    setExporting(true);
    try {
      // Temporarily move the element on-screen so html-to-image can capture it
      const el = exportRef.current;
      const prevPos = el.style.position;
      const prevLeft = el.style.left;
      const prevTop = el.style.top;
      el.style.position = "fixed";
      el.style.left = "0";
      el.style.top = "0";

      const dataUrl = await toPng(el, {
        backgroundColor: "#1e1e2e",
        pixelRatio: 2,
      });

      // Restore off-screen position
      el.style.position = prevPos;
      el.style.left = prevLeft;
      el.style.top = prevTop;

      const link = document.createElement("a");
      link.download = `${snippet.title.replace(/[^a-zA-Z0-9]/g, "-")}.png`;
      link.href = dataUrl;
      link.click();
    } catch (err) {
      toast.error(
        err instanceof Error ? err.message : "Failed to export image",
      );
    } finally {
      setExporting(false);
    }
  };

  // Hidden div for image export
  const codeLines = snippet.code.split("\n");
  const exportCode =
    codeLines.length > 50
      ? [...codeLines.slice(0, 50), "// ...truncated"].join("\n")
      : snippet.code;

  return (
    <>
      {/* Hidden export target */}
      <div
        ref={exportRef}
        style={{
          position: "absolute",
          left: "-9999px",
          top: "-9999px",
          zIndex: -1,
          padding: "32px",
          fontFamily: "monospace",
          fontSize: "14px",
          lineHeight: "1.5",
          color: "#cdd6f4",
          backgroundColor: "#1e1e2e",
          borderRadius: "12px",
          minWidth: "600px",
          maxWidth: "800px",
        }}
      >
        <div
          style={{
            display: "flex",
            justifyContent: "space-between",
            alignItems: "center",
            marginBottom: "16px",
          }}
        >
          <div>
            <div style={{ fontWeight: 700, fontSize: "16px" }}>
              {snippet.title}
            </div>
            <div
              style={{
                display: "inline-block",
                background: "#313244",
                padding: "2px 8px",
                borderRadius: "4px",
                fontSize: "12px",
                marginTop: "4px",
              }}
            >
              {snippet.language}
            </div>
          </div>
          <div style={{ fontSize: "12px", opacity: 0.5 }}>SnippetVault</div>
        </div>
        <pre
          style={{
            margin: 0,
            whiteSpace: "pre-wrap",
            wordBreak: "break-word",
          }}
        >
          {exportCode}
        </pre>
      </div>

      <Popover open={isShareMenuOpen} onOpenChange={setShareMenuOpen}>
        <PopoverTrigger asChild>
          <Button variant="outline" size="sm">
            <Share2 className="size-4 mr-1" />
            Share
          </Button>
        </PopoverTrigger>
        <PopoverContent className="w-80" align="end">
          <div className="space-y-3">
            <h4 className="font-medium text-sm">Share Snippet</h4>

            {/* Public URL */}
            <div className="space-y-1.5">
              <p className="text-xs text-muted-foreground">Public URL</p>
              {snippet.is_public ? (
                <div className="flex gap-1.5">
                  <Input value={publicUrl} readOnly className="text-xs h-8" />
                  <Button
                    variant="outline"
                    size="sm"
                    className="shrink-0"
                    onClick={handleCopyLink}
                  >
                    {linkCopied ? (
                      <>
                        <Check className="size-3 mr-1" />
                        Copied!
                      </>
                    ) : (
                      <>
                        <Link2 className="size-3 mr-1" />
                        Copy
                      </>
                    )}
                  </Button>
                </div>
              ) : (
                <p className="text-xs text-muted-foreground italic">
                  Make this snippet public to get a shareable URL
                </p>
              )}
            </div>

            <Separator />

            {/* Copy Shareable Link */}
            <Button
              variant="outline"
              size="sm"
              className="w-full"
              onClick={handleCopyLink}
            >
              {linkCopied ? (
                <>
                  <Check className="size-4 mr-1.5" />
                  Link Copied!
                </>
              ) : (
                <>
                  <Copy className="size-4 mr-1.5" />
                  Copy Shareable Link
                </>
              )}
            </Button>

            <Separator />

            {/* Share with specific users */}
            <div className="space-y-2">
              <p className="text-xs text-muted-foreground">
                Share with specific users
              </p>
              <form onSubmit={handleShare} className="flex gap-1.5">
                <Input
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="user@email.com"
                  type="email"
                  className="text-xs h-8"
                />
                <Button
                  type="submit"
                  size="sm"
                  disabled={addShareMutation.isPending}
                >
                  <Mail className="size-3" />
                </Button>
              </form>
              {user?.email === email.trim() && email.trim() && (
                <p className="text-xs text-destructive">
                  You cannot share a snippet with yourself
                </p>
              )}

              {shares && shares.length > 0 && (
                <div className="space-y-1 mt-2">
                  {shares.map((share) => (
                    <div
                      key={share.id}
                      className="flex items-center justify-between text-xs"
                    >
                      <span>{share.profiles?.display_name ?? "User"}</span>
                      <Button
                        variant="ghost"
                        size="icon-xs"
                        onClick={() => removeShareMutation.mutate(share.id)}
                      >
                        <X className="size-3" />
                      </Button>
                    </div>
                  ))}
                </div>
              )}
            </div>

            <Separator />

            {/* Export as Image */}
            <Button
              variant="outline"
              size="sm"
              className="w-full"
              onClick={handleExportImage}
              disabled={exporting}
            >
              {exporting ? (
                <>
                  <Loader2 className="size-4 mr-1.5 animate-spin" />
                  Exporting…
                </>
              ) : (
                <>
                  <ImageDown className="size-4 mr-1.5" />
                  Export as Image
                </>
              )}
            </Button>
          </div>
        </PopoverContent>
      </Popover>
    </>
  );
}
