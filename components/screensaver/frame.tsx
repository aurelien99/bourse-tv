"use client";

import { useEffect, useRef, useState } from "react";
import { ParisClock } from "@/components/clock";
import { ScreensaverScene } from "@/components/screensaver/scene";
import { cycleMode, MODE_COPY } from "@/lib/ranges";
import type { ConcreteMode, Quote, ScreensaverMode } from "@/lib/types";

export function ScreensaverFrame({
  quotes,
  index,
  mode,
  now,
  onAdvance,
}: {
  quotes: Quote[];
  index: number;
  mode: ScreensaverMode;
  now: Date | null;
  onAdvance: () => void;
}) {
  const [shufflePick, setShufflePick] = useState<ConcreteMode>("horizon");
  const advanceRef = useRef(onAdvance);
  useEffect(() => {
    advanceRef.current = onAdvance;
  });

  useEffect(() => {
    if (mode !== "shuffle") return;
    const timer = window.setInterval(() => {
      setShufflePick((current) => cycleMode(current, 1));
    }, 36_000);
    return () => window.clearInterval(timer);
  }, [mode]);

  const concrete: ConcreteMode = mode === "shuffle" ? shufflePick : mode;
  const single =
    concrete === "horizon" || concrete === "projector" || concrete === "slideshow" || concrete === "candles";

  useEffect(() => {
    if (!single || quotes.length < 2) return;
    const timer = window.setInterval(() => advanceRef.current(), 15_000);
    return () => window.clearInterval(timer);
  }, [concrete, quotes.length, single]);

  const title = mode === "shuffle" ? `Aléatoire · ${MODE_COPY[concrete].title}` : MODE_COPY[mode].title;

  return (
    <div className="fixed inset-0 z-40 bg-black" data-testid="screensaver">
      <ScreensaverScene quotes={quotes} index={index} mode={concrete} />
      <div className="pointer-events-none absolute top-[3.5vh] right-[4vw]">
        <ParisClock now={now} />
      </div>
      <div className="pointer-events-none absolute bottom-[3vh] left-[4vw] right-[4vw] flex items-end justify-between gap-4 text-sm text-white/40">
        <p>{title}</p>
        <p>← → écran · ↑↓ valeur · Échap quitter</p>
      </div>
      <p className="sr-only">
        Spectacle {title}. {quotes[index]?.name ?? ""} {quotes[index]?.price ?? ""}
      </p>
    </div>
  );
}
