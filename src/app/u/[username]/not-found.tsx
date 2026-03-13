export default function ProfileNotFound() {
  return (
    <div className="flex min-h-screen items-center justify-center bg-background">
      <div className="text-center space-y-4">
        <h1 className="text-4xl font-bold">404</h1>
        <p className="text-muted-foreground text-lg">User not found</p>
        <p className="text-sm text-muted-foreground">
          This profile doesn&apos;t exist or has been removed.
        </p>
      </div>
    </div>
  );
}
