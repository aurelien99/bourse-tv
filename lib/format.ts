import type { Instrument } from "@/lib/types";

export type Tone = "up" | "down" | "flat";

export function toneOf(change: number): Tone {
  if (change > 0) return "up";
  if (change < 0) return "down";
  return "flat";
}

export function toneClass(tone: Tone): string {
  switch (tone) {
    case "up":
      return "text-up";
    case "down":
      return "text-down";
    case "flat":
      return "text-white/70";
    default: {
      const unreachable: never = tone;
      return unreachable;
    }
  }
}

export function toneColor(tone: Tone): string {
  switch (tone) {
    case "up":
      return "#30d158";
    case "down":
      return "#ff453a";
    case "flat":
      return "rgba(255,255,255,0.72)";
    default: {
      const unreachable: never = tone;
      return unreachable;
    }
  }
}

export function instrumentLabel(instrument: Instrument): string {
  switch (instrument) {
    case "EQUITY":
      return "Action";
    case "INDEX":
      return "Indice";
    case "ETF":
      return "ETF";
    case "OTHER":
      return "Valeur";
    default: {
      const unreachable: never = instrument;
      return unreachable;
    }
  }
}

const CURRENCY = /^[A-Z]{3}$/;

export function formatPrice(
  value: number,
  currency: string,
  instrument: Instrument,
  digits = 2,
): string {
  const maximumFractionDigits = digits;
  const minimumFractionDigits = Math.min(2, digits);
  if (instrument === "INDEX" || !CURRENCY.test(currency)) {
    return new Intl.NumberFormat("fr-FR", {
      minimumFractionDigits,
      maximumFractionDigits,
    }).format(value);
  }
  try {
    return new Intl.NumberFormat("fr-FR", {
      style: "currency",
      currency,
      currencyDisplay: "narrowSymbol",
      minimumFractionDigits,
      maximumFractionDigits,
    }).format(value);
  } catch {
    return `${new Intl.NumberFormat("fr-FR", {
      minimumFractionDigits,
      maximumFractionDigits,
    }).format(value)} ${currency}`;
  }
}

export function formatSigned(value: number, digits = 2): string {
  return new Intl.NumberFormat("fr-FR", {
    minimumFractionDigits: Math.min(2, digits),
    maximumFractionDigits: digits,
    signDisplay: "exceptZero",
  }).format(value);
}

export function formatPercent(value: number): string {
  const formatted = new Intl.NumberFormat("fr-FR", {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
    signDisplay: "exceptZero",
  }).format(value);
  return `${formatted} %`;
}

export function formatVolume(value: number | null): string {
  if (value == null || value <= 0) return "—";
  return new Intl.NumberFormat("fr-FR", {
    notation: "compact",
    maximumFractionDigits: 1,
  }).format(value);
}

export function formatScrubTime(unixSeconds: number, mode: "intraday" | "day" | "month" | "year"): string {
  if (mode === "intraday") return formatAxisTime(unixSeconds, "intraday");
  return new Intl.DateTimeFormat("fr-FR", {
    timeZone: "Europe/Paris",
    day: "numeric",
    month: "short",
    year: "numeric",
  }).format(new Date(unixSeconds * 1000));
}

export function formatAxisTime(unixSeconds: number, mode: "intraday" | "day" | "month" | "year"): string {
  const date = new Date(unixSeconds * 1000);
  if (mode === "intraday") {
    return new Intl.DateTimeFormat("fr-FR", {
      timeZone: "Europe/Paris",
      hour: "2-digit",
      minute: "2-digit",
    }).format(date);
  }
  if (mode === "day") {
    return new Intl.DateTimeFormat("fr-FR", {
      timeZone: "Europe/Paris",
      day: "numeric",
      month: "short",
    }).format(date);
  }
  if (mode === "month") {
    return new Intl.DateTimeFormat("fr-FR", {
      timeZone: "Europe/Paris",
      month: "short",
    }).format(date);
  }
  return new Intl.DateTimeFormat("fr-FR", {
    timeZone: "Europe/Paris",
    year: "numeric",
  }).format(date);
}

export function formatPlain(value: number): string {
  return new Intl.NumberFormat("fr-FR", {
    maximumFractionDigits: Math.abs(value) >= 100 ? 0 : 2,
    minimumFractionDigits: Math.abs(value) >= 100 ? 0 : 2,
  }).format(value);
}

export function formatRatio(value: number | null, digits = 2): string {
  if (value == null || !Number.isFinite(value)) return "—";
  return new Intl.NumberFormat("fr-FR", {
    minimumFractionDigits: digits,
    maximumFractionDigits: digits,
  }).format(value);
}

export function formatYield(value: number | null): string {
  if (value == null || !Number.isFinite(value)) return "—";
  const percent = Math.abs(value) <= 1 ? value * 100 : value;
  const formatted = new Intl.NumberFormat("fr-FR", {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  }).format(percent);
  return `${formatted} %`;
}

export function formatCap(value: number | null): string {
  if (value == null || !Number.isFinite(value) || value <= 0) return "—";
  const abs = Math.abs(value);
  const compact = (divisor: number, suffix: string, digits: number) => {
    const amount = value / divisor;
    const text = new Intl.NumberFormat("fr-FR", {
      maximumFractionDigits: digits,
      minimumFractionDigits: digits,
    }).format(amount);
    return `${text} ${suffix}`;
  };
  if (abs >= 1e12) return compact(1e12, "Bn", 2);
  if (abs >= 1e9) return compact(1e9, "Md", 2);
  if (abs >= 1e6) return compact(1e6, "M", 1);
  return formatVolume(value);
}

export function sourceOf(samples: number, total: number): "yahoo" | "sample" | "mixed" {
  if (total === 0 || samples === 0) return "yahoo";
  if (samples === total) return "sample";
  return "mixed";
}
