"use client";

import { useEffect, useState } from "react";

type Status = "checking" | "ok" | "down";

async function check(path: string): Promise<Status> {
  try {
    const response = await fetch(path, { cache: "no-store" });
    return response.ok ? "ok" : "down";
  } catch {
    return "down";
  }
}

function Row({ label, status }: { label: string; status: Status }) {
  return (
    <p className="text-lg">
      {label}: <span className="font-semibold">{status}</span>
    </p>
  );
}

export default function HealthStatus() {
  const [api, setApi] = useState<Status>("checking");
  const [db, setDb] = useState<Status>("checking");

  useEffect(() => {
    check("/api/health").then(setApi);
    check("/api/health/db").then(setDb);
  }, []);

  return (
    <div className="mt-6 space-y-2">
      <Row label="Api" status={api} />
      <Row label="DB" status={db} />
    </div>
  );
}
