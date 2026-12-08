"use client";

import { useEffect, useState } from "react";

export function useNow(): Date | null {
  const [now, setNow] = useState<Date | null>(null);
  useEffect(() => {
    const starter = window.setTimeout(() => setNow(new Date()), 0);
    const timer = window.setInterval(() => setNow(new Date()), 15_000);
    return () => {
      window.clearTimeout(starter);
      window.clearInterval(timer);
    };
  }, []);
  return now;
}

export function ParisClock({ now }: { now: Date | null }) {
  if (!now) {
    return <span className="inline-block min-w-14 text-right tabular-nums text-white/0">00:00</span>;
  }
  const time = new Intl.DateTimeFormat("fr-FR", {
    timeZone: "Europe/Paris",
    hour: "2-digit",
    minute: "2-digit",
  }).format(now);
  const date = new Intl.DateTimeFormat("fr-FR", {
    timeZone: "Europe/Paris",
    weekday: "short",
    day: "numeric",
    month: "short",
  }).format(now);
  return (
    <div className="text-right">
      <p className="text-2xl font-medium tabular-nums tracking-tight md:text-3xl">{time}</p>
      <p className="text-sm text-white/50 capitalize">{date}</p>
    </div>
  );
}
