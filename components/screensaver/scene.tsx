"use client";

import { Candles } from "@/components/screensaver/candles";
import { Horizon } from "@/components/screensaver/horizon";
import { Mosaic } from "@/components/screensaver/mosaic";
import { Orbit } from "@/components/screensaver/orbit";
import { Projector } from "@/components/screensaver/projector";
import { Ribbon } from "@/components/screensaver/ribbon";
import { Slideshow } from "@/components/screensaver/slideshow";
import type { ConcreteMode, Quote } from "@/lib/types";

export function ScreensaverScene({
  quotes,
  index,
  mode,
}: {
  quotes: Quote[];
  index: number;
  mode: ConcreteMode;
}) {
  const quote = quotes[index] ?? quotes[0];

  if (!quote) {
    return (
      <div className="flex h-full items-center justify-center bg-black px-10 text-center">
        <p className="text-3xl font-medium tracking-tight">Ajoutez des favoris pour lancer le spectacle.</p>
      </div>
    );
  }

  if (mode === "mosaic" || mode === "ribbon" || mode === "orbit") {
    return (
      <div className="h-full w-full animate-fade-in">
        <Ensemble quotes={quotes} index={index} mode={mode} />
      </div>
    );
  }

  return (
    <div key={`${mode}-${quote.symbol}`} className="h-full w-full animate-fade-in">
      <Single quote={quote} mode={mode} />
    </div>
  );
}

function Single({ quote, mode }: { quote: Quote; mode: ConcreteMode }) {
  switch (mode) {
    case "horizon":
      return <Horizon quote={quote} />;
    case "projector":
      return <Projector quote={quote} />;
    case "slideshow":
      return <Slideshow quote={quote} />;
    case "candles":
      return <Candles quote={quote} />;
    case "mosaic":
    case "ribbon":
    case "orbit":
      return null;
    default: {
      const unreachable: never = mode;
      return unreachable;
    }
  }
}

function Ensemble({ quotes, index, mode }: { quotes: Quote[]; index: number; mode: ConcreteMode }) {
  switch (mode) {
    case "mosaic":
      return <Mosaic quotes={quotes} featured={index} />;
    case "ribbon":
      return <Ribbon quotes={quotes} />;
    case "orbit":
      return <Orbit quotes={quotes} />;
    case "horizon":
    case "projector":
    case "slideshow":
    case "candles":
      return null;
    default: {
      const unreachable: never = mode;
      return unreachable;
    }
  }
}
