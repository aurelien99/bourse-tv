import type { ConcreteMode, RangeKey, ScreensaverMode } from "@/lib/types";
import { CONCRETE_MODES, SCREENSAVER_MODES } from "@/lib/types";

export const RANGE_KEYS = ["1d", "5d", "1mo", "3mo", "6mo", "ytd", "1y", "2y", "5y", "10y", "max"] as const;

export function isRangeKey(value: string): value is RangeKey {
  return (RANGE_KEYS as readonly string[]).includes(value);
}

export const RANGE_SHORT: Record<RangeKey, string> = {
  "1d": "1J",
  "5d": "1S",
  "1mo": "1M",
  "3mo": "3M",
  "6mo": "6M",
  ytd: "AAJ",
  "1y": "1A",
  "2y": "2A",
  "5y": "5A",
  "10y": "10A",
  max: "TOUT",
};

export const RANGE_PHRASE: Record<RangeKey, string> = {
  "1d": "Aujourd'hui",
  "5d": "Semaine passée",
  "1mo": "Mois passé",
  "3mo": "3 derniers mois",
  "6mo": "6 derniers mois",
  ytd: "Année à ce jour",
  "1y": "Année passée",
  "2y": "2 dernières années",
  "5y": "5 dernières années",
  "10y": "10 dernières années",
  max: "Depuis l'origine",
};

export type AxisMode = "intraday" | "day" | "month" | "year";

export function axisMode(range: RangeKey): AxisMode {
  switch (range) {
    case "1d":
      return "intraday";
    case "5d":
    case "1mo":
      return "day";
    case "3mo":
    case "6mo":
    case "ytd":
    case "1y":
      return "month";
    case "2y":
    case "5y":
    case "10y":
    case "max":
      return "year";
    default: {
      const unreachable: never = range;
      return unreachable;
    }
  }
}

export const RANGE_QUERY: Record<RangeKey, { range: string; interval: string }> = {
  "1d": { range: "1d", interval: "5m" },
  "5d": { range: "5d", interval: "15m" },
  "1mo": { range: "1mo", interval: "1d" },
  "3mo": { range: "3mo", interval: "1d" },
  "6mo": { range: "6mo", interval: "1d" },
  ytd: { range: "ytd", interval: "1d" },
  "1y": { range: "1y", interval: "1d" },
  "2y": { range: "2y", interval: "1wk" },
  "5y": { range: "5y", interval: "1wk" },
  "10y": { range: "10y", interval: "1wk" },
  max: { range: "max", interval: "1mo" },
};

export function isScreensaverMode(value: string): value is ScreensaverMode {
  return (SCREENSAVER_MODES as readonly string[]).includes(value);
}

export function isConcreteMode(value: ScreensaverMode): value is ConcreteMode {
  return value !== "shuffle";
}

export function cycleMode(current: ScreensaverMode, direction: -1 | 1): ConcreteMode {
  const base: ConcreteMode = isConcreteMode(current) ? current : "horizon";
  const index = CONCRETE_MODES.indexOf(base);
  const next = (index + direction + CONCRETE_MODES.length) % CONCRETE_MODES.length;
  return CONCRETE_MODES[next] ?? "horizon";
}

export const MODE_COPY: Record<ScreensaverMode, { title: string; blurb: string }> = {
  horizon: {
    title: "Horizon",
    blurb: "Une valeur à la fois, puis la suivante, en fondu.",
  },
  projector: {
    title: "Projecteur",
    blurb: "Le cours en très gros plan, avec un lent travelling.",
  },
  slideshow: {
    title: "Diaporama",
    blurb: "Chaque favori défile comme une photographie.",
  },
  mosaic: {
    title: "Mosaïque",
    blurb: "Tous les favoris, d'un seul regard.",
  },
  ribbon: {
    title: "Ruban",
    blurb: "Le bandeau de cotation, en plusieurs rythmes.",
  },
  candles: {
    title: "Bougies",
    blurb: "Le graphique occupe tout l'écran.",
  },
  orbit: {
    title: "Orbite",
    blurb: "Les variations flottent dans la pièce.",
  },
  shuffle: {
    title: "Aléatoire",
    blurb: "Les écrans s'enchaînent, l'un après l'autre.",
  },
};
