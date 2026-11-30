import { useEffect, useState } from "react";

type Health = { status: "ok" | "degraded"; commit: string; checkedAt: number };

// Polls the health endpoint and shows the deployed commit.
export function HealthBadge({ url = "/api/health", every = 30_000 }: { url?: string; every?: number }) {
  const [health, setHealth] = useState<Health | null>(null);

  useEffect(() => {
    let cancelled = false;
    const load = async () => {
      const res = await fetch(url);
      const body = (await res.json()) as Omit<Health, "checkedAt">;
      if (!cancelled) setHealth({ ...body, checkedAt: Date.now() });
    };
    load();
    const id = setInterval(load, every);
    return () => {
      cancelled = true;
      clearInterval(id);
    };
  }, [url, every]);

  if (!health) return <span className="badge muted">checking…</span>;
  return <span className={`badge ${health.status}`}>{health.commit.slice(0, 7)}</span>;
}
