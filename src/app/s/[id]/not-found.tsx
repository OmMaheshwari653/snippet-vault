export default function SnippetNotFound() {
  return (
    <div className="flex min-h-screen items-center justify-center bg-background">
      <div className="text-center space-y-4">
        <h1 className="text-4xl font-bold">404</h1>
        <p className="text-muted-foreground text-lg">Snippet not found</p>
        <p className="text-sm text-muted-foreground">
          This snippet may be private, deleted, or the link is incorrect.
        </p>
      </div>
    </div>
  );
}
