"use client";

import { useCallback, useState } from "react";
import { Prism as SyntaxHighlighter } from "react-syntax-highlighter";
import { oneDark } from "react-syntax-highlighter/dist/esm/styles/prism";
import { Check, Copy } from "lucide-react";
import { Button } from "@/components/ui/button";

interface CodeBlockProps {
  code: string;
  language: string;
  maxLines?: number;
  showCopyButton?: boolean;
}

export function CodeBlock({
  code,
  language,
  maxLines,
  showCopyButton = true,
}: CodeBlockProps) {
  const [copied, setCopied] = useState(false);

  const displayCode = maxLines
    ? code.split("\n").slice(0, maxLines).join("\n")
    : code;
  const isTruncated = maxLines && code.split("\n").length > maxLines;

  const handleCopy = useCallback(async () => {
    try {
      await navigator.clipboard.writeText(code);
    } catch {
      // Textarea fallback for older browsers / http
      const textarea = document.createElement("textarea");
      textarea.value = code;
      textarea.style.position = "fixed";
      textarea.style.opacity = "0";
      document.body.appendChild(textarea);
      textarea.select();
      document.execCommand("copy");
      document.body.removeChild(textarea);
    }
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  }, [code]);

  return (
    <div className="relative group">
      {showCopyButton && (
        <Button
          variant="ghost"
          size="icon-xs"
          className="absolute top-2 right-2 opacity-0 group-hover:opacity-100 transition-opacity z-10 bg-background/80"
          onClick={handleCopy}
        >
          {copied ? (
            <Check className="size-3 text-green-500" />
          ) : (
            <Copy className="size-3" />
          )}
        </Button>
      )}
      <SyntaxHighlighter
        language={language}
        style={oneDark}
        customStyle={{
          margin: 0,
          borderRadius: "0.5rem",
          fontSize: "0.8rem",
          maxHeight: maxLines ? undefined : "400px",
        }}
        wrapLongLines
      >
        {displayCode}
      </SyntaxHighlighter>
      {isTruncated && (
        <div className="text-xs text-muted-foreground mt-1">…truncated</div>
      )}
    </div>
  );
}
