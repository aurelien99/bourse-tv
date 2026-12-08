import { downsample } from "@/lib/geometry";
import type { Candle, ChartSeries, Instrument, Quote, RangeKey } from "@/lib/types";

type CatalogEntry = {
  name: string;
  exchange: string;
  currency: string;
  instrument: Instrument;
  price: number;
  previousClose: number;
};

// Sample data, used only when the Yahoo Finance endpoints do not answer.
// These prices and previous closes are fixed example values, not live or official market data,
// and their origin is not documented. Every quote and chart built from this catalog carries
// `sample: true`, and the home screen then shows the "Données d'exemple" badge.
const CATALOG: Record<string, CatalogEntry> = {
  "^FCHI": { name: "CAC 40", exchange: "Paris", currency: "EUR", instrument: "INDEX", price: 7927.75, previousClose: 8080.74 },
  "^GSPC": { name: "S&P 500", exchange: "SNP", currency: "USD", instrument: "INDEX", price: 6910.39, previousClose: 7175.83 },
  "MC.PA": { name: "LVMH", exchange: "Paris", currency: "EUR", instrument: "EQUITY", price: 381.95, previousClose: 391.9 },
  "OR.PA": { name: "L'Oréal", exchange: "Paris", currency: "EUR", instrument: "EQUITY", price: 435, previousClose: 436.55 },
  "AIR.PA": { name: "Airbus", exchange: "Paris", currency: "EUR", instrument: "EQUITY", price: 189.96, previousClose: 198.14 },
  "TTE.PA": { name: "TotalEnergies", exchange: "Paris", currency: "EUR", instrument: "EQUITY", price: 78.19, previousClose: 79.16 },
  "RMS.PA": { name: "Hermès", exchange: "Paris", currency: "EUR", instrument: "EQUITY", price: 1225.5, previousClose: 1272 },
  "ASML.AS": { name: "ASML", exchange: "Amsterdam", currency: "EUR", instrument: "EQUITY", price: 1168, previousClose: 1288.2 },
  AAPL: { name: "Apple", exchange: "NasdaqGS", currency: "USD", instrument: "EQUITY", price: 342.56, previousClose: 349.21 },
  NVDA: { name: "NVIDIA", exchange: "NasdaqGS", currency: "USD", instrument: "EQUITY", price: 125.53, previousClose: 145.98 },
  MSFT: { name: "Microsoft", exchange: "NasdaqGS", currency: "USD", instrument: "EQUITY", price: 484.52, previousClose: 498.3 },
  AMZN: { name: "Amazon", exchange: "NasdaqGS", currency: "USD", instrument: "EQUITY", price: 246.82, previousClose: 257.37 },
};

function hash(symbol: string): number {
  let value = 2166136261;
  for (const char of symbol) value = Math.imul(value ^ char.charCodeAt(0), 16777619);
  return value >>> 0;
}

function wave(seed: number, start: number, end: number, count: number): number[] {
  const points: number[] = [];
  let state = seed || 1;
  for (let index = 0; index < count; index += 1) {
    const progress = count === 1 ? 1 : index / (count - 1);
    state = (state * 48271) % 2147483647;
    const noise = (state / 2147483647 - 0.5) * Math.abs(end - start) * 0.55;
    points.push(start + (end - start) * progress + noise * Math.sin(progress * Math.PI));
  }
  if (points.length > 0) {
    points[0] = start;
    points[points.length - 1] = end;
  }
  return points;
}

function profile(symbol: string): CatalogEntry {
  const known = CATALOG[symbol];
  if (known) return known;
  const seed = hash(symbol);
  const price = 20 + (seed % 4000) / 10;
  return {
    name: symbol,
    exchange: "Hors ligne",
    currency: symbol.endsWith(".PA") || symbol.endsWith(".AS") || symbol.endsWith(".DE") ? "EUR" : "USD",
    instrument: symbol.startsWith("^") ? "INDEX" : "EQUITY",
    price,
    previousClose: price * (1 + ((seed % 70) - 35) / 1000),
  };
}

export function sampleQuote(symbol: string): Quote {
  const entry = profile(symbol);
  const closes = wave(hash(symbol), entry.previousClose, entry.price, 36);
  const change = entry.price - entry.previousClose;
  const now = 1_763_000_000;
  return {
    symbol,
    name: entry.name,
    exchange: entry.exchange,
    currency: entry.currency,
    instrument: entry.instrument,
    price: entry.price,
    previousClose: entry.previousClose,
    change,
    changePercent: entry.previousClose ? (change / entry.previousClose) * 100 : 0,
    dayHigh: Math.max(entry.price, entry.previousClose),
    dayLow: Math.min(entry.price, entry.previousClose),
    volume: null,
    fiftyTwoWeekHigh: null,
    fiftyTwoWeekLow: null,
    decimals: entry.price >= 1000 ? 2 : 2,
    sparkline: closes,
    sparkTimes: closes.map((_, index) => now - (closes.length - 1 - index) * 900),
    marketTime: now,
    sample: true,
  };
}

function candlesFrom(closes: number[], start: number, step: number): Candle[] {
  return closes.map((close, index) => {
    const open = closes[index - 1] ?? close;
    return {
      time: start + index * step,
      open,
      high: Math.max(open, close),
      low: Math.min(open, close),
      close,
      volume: null,
    };
  });
}

export function sampleChart(symbol: string, range: RangeKey): ChartSeries {
  const quote = sampleQuote(symbol);
  const count = range === "1d" ? 36 : range === "5d" ? 40 : 72;
  const step = range === "1d" ? 300 : range === "5d" ? 3600 : range === "10y" || range === "max" ? 604800 : 86400;
  const closes = downsample(wave(hash(`${symbol}:${range}`), quote.previousClose, quote.price, count), count);
  const start = (quote.marketTime ?? 1_763_000_000) - step * closes.length;
  const candles = candlesFrom(closes, start, step);
  return {
    symbol,
    range,
    currency: quote.currency,
    instrument: quote.instrument,
    previousClose: quote.previousClose,
    open: candles[0]?.open ?? null,
    averageVolume: null,
    marketCap: null,
    pe: null,
    eps: null,
    beta: null,
    dividendYield: null,
    points: closes.map((close, index) => ({ time: start + index * step, close })),
    candles,
    sample: true,
  };
}
