"use client";

import { useEffect, useState } from "react";
import { ScreensaverScene } from "@/components/screensaver/scene";
import { TvButton } from "@/components/tv-button";
import { MODE_COPY } from "@/lib/ranges";
import { CONCRETE_MODES, SCREENSAVER_MODES, type ConcreteMode, type Quote, type ScreensaverMode } from "@/lib/types";
import { cn } from "@/lib/utils";

export function ModeGallery({
  quotes,
  index,
  onFocus,
  onLaunch,
  onBack,
}: {
  quotes: Quote[];
  index: number;
  onFocus: (index: number) => void;
  onLaunch: (mode: ScreensaverMode) => void;
  onBack: () => void;
}) {
  const mode = SCREENSAVER_MODES[index] ?? "horizon";
  const copy = MODE_COPY[mode];
  const preview = useShufflePreview(mode);

  useEffect(() => {
    document.querySelector(`[data-mode="${mode}"]`)?.scrollIntoView({ inline: "center", block: "nearest" });
  }, [mode]);

  return (
    <div className="flex h-full min-h-0 flex-col px-[4vw] py-[3vh]" data-testid="gallery">
      <header className="flex items-center justify-between gap-3">
        <div>
          <p className="text-sm tracking-[0.16em] text-white/45">VEILLE</p>
          <h1 className="text-3xl font-medium tracking-tight md:text-4xl">Choisir un écran</h1>
        </div>
        <TvButton variant="secondary" onClick={onBack}>
          Favoris
        </TvButton>
      </header>

      <button
        type="button"
        className="relative mt-4 min-h-[34vh] flex-1 overflow-hidden rounded-[28px] bg-black text-left"
        onClick={() => onLaunch(mode)}
      >
        <div
          className="pointer-events-none absolute top-0 left-0 origin-top-left"
          style={{ width: "300%", height: "300%", transform: "scale(0.3333)" }}
        >
          <ScreensaverScene quotes={quotes} index={0} mode={preview} />
        </div>
      </button>

      <div className="mt-4">
        <h2 className="text-2xl font-medium tracking-tight">{copy.title}</h2>
        <p className="mt-1 text-white/60">{copy.blurb}</p>
      </div>

      <div className="mt-4 flex gap-3 overflow-x-auto pb-2">
        {SCREENSAVER_MODES.map((item, itemIndex) => (
          <button
            key={item}
            type="button"
            data-mode={item}
            onMouseEnter={() => onFocus(itemIndex)}
            onFocus={() => onFocus(itemIndex)}
            onClick={() => onLaunch(item)}
            className={cn(
              "w-36 shrink-0 rounded-2xl bg-white/[0.04] p-3 text-left md:w-44",
              itemIndex === index && "bg-white/10 ring-2 ring-white",
            )}
          >
            <Poster mode={item} />
            <p className="mt-2 text-sm font-medium">{MODE_COPY[item].title}</p>
          </button>
        ))}
      </div>
      <p className="pt-2 text-sm text-white/40">← → choisir · OK lancer · Échap favoris</p>
    </div>
  );
}

function useShufflePreview(mode: ScreensaverMode): ConcreteMode {
  const [pick, setPick] = useState<ConcreteMode>("horizon");
  useEffect(() => {
    if (mode !== "shuffle") return;
    const timer = window.setInterval(() => {
      setPick((current) => {
        const index = CONCRETE_MODES.indexOf(current);
        return CONCRETE_MODES[(index + 1) % CONCRETE_MODES.length] ?? "horizon";
      });
    }, 5000);
    return () => window.clearInterval(timer);
  }, [mode]);
  if (mode === "shuffle") return pick;
  return mode;
}

function Poster({ mode }: { mode: ScreensaverMode }) {
  switch (mode) {
    case "horizon":
      return <div className="h-16 rounded-xl bg-gradient-to-t from-emerald-500/50 to-transparent" />;
    case "projector":
      return <div className="flex h-16 items-center justify-center rounded-xl bg-white/5 text-2xl font-medium">242</div>;
    case "slideshow":
      return <div className="h-16 rounded-xl bg-[linear-gradient(160deg,transparent_40%,rgba(48,209,88,0.7))]" />;
    case "mosaic":
      return (
        <div className="grid h-16 grid-cols-2 gap-1">
          <span className="rounded bg-white/15" />
          <span className="rounded bg-white/10" />
          <span className="rounded bg-emerald-400/30" />
          <span className="rounded bg-red-400/30" />
        </div>
      );
    case "ribbon":
      return (
        <div className="flex h-16 flex-col justify-center gap-1.5">
          <span className="h-1.5 w-full rounded bg-white/50" />
          <span className="h-1 w-4/5 rounded bg-white/30" />
          <span className="h-1 w-3/5 rounded bg-white/20" />
        </div>
      );
    case "candles":
      return (
        <div className="flex h-16 items-end gap-1">
          <span className="h-6 w-2 bg-emerald-400" />
          <span className="h-10 w-2 bg-red-400" />
          <span className="h-8 w-2 bg-emerald-400" />
          <span className="h-12 w-2 bg-emerald-400" />
          <span className="h-5 w-2 bg-red-400" />
        </div>
      );
    case "orbit":
      return (
        <div className="relative h-16">
          <span className="absolute top-1 left-3 size-4 rounded-full bg-emerald-400/80" />
          <span className="absolute top-6 right-4 size-5 rounded-full bg-red-400/80" />
          <span className="absolute bottom-1 left-10 size-3 rounded-full bg-white/70" />
        </div>
      );
    case "shuffle":
      return <div className="flex h-16 items-center justify-center text-3xl text-white/80">∞</div>;
    default: {
      const unreachable: never = mode;
      return unreachable;
    }
  }
}
