"use client";

import { useEffect, useState } from "react";
import { MarketChart, type MarketPoint } from "@/components/charts/market-chart";
import { PercentPill } from "@/components/percent-pill";
import { TvButton } from "@/components/tv-button";
import { useChart } from "@/components/market-data";
import {
  formatCap,
  formatPrice,
  formatRatio,
  formatVolume,
  formatYield,
} from "@/lib/format";
import { axisMode, RANGE_KEYS, RANGE_PHRASE, RANGE_SHORT } from "@/lib/ranges";
import { sessionLabel } from "@/lib/sessions";
import type { Quote, RangeKey } from "@/lib/types";
import { cn } from "@/lib/utils";

type DetailZone = "back" | "chart" | "range" | "sleep" | "remove";

export function DetailScreen({
  quote,
  zone,
  range,
  now,
  onBack,
  onRange,
  onSleep,
  onRemove,
}: {
  quote: Quote;
  zone: DetailZone;
  range: RangeKey;
  now: Date | null;
  onBack: () => void;
  onRange: (range: RangeKey) => void;
  onSleep: () => void;
  onRemove: () => void;
}) {
  const { series, status } = useChart(quote.symbol, range);
  const [scrub, setScrub] = useState<{ range: RangeKey; index: number } | null>(null);
  const points = chartPoints(quote, range, series?.points ?? [], series?.candles ?? []);
  const closes = points.map((point) => point.close);
  const first = closes[0];
  const last = closes[closes.length - 1];
  let change = quote.change;
  let percent = quote.changePercent;
  if (range !== "1d" && first != null && last != null && first !== 0) {
    change = last - first;
    percent = ((last - first) / first) * 100;
  }
  const scrubIndex = zone === "chart" && scrub?.range === range ? scrub.index : null;

  useEffect(() => {
    if (zone !== "chart") return;
    function onKey(event: KeyboardEvent) {
      if (event.key !== "ArrowLeft" && event.key !== "ArrowRight") return;
      const lastIndex = points.length - 1;
      if (lastIndex < 1) return;
      const step = Math.max(1, Math.round(lastIndex / 36));
      setScrub((current) => {
        const start = current?.range === range ? current.index : lastIndex;
        const next = event.key === "ArrowRight" ? Math.min(lastIndex, start + step) : Math.max(0, start - step);
        return { range, index: next };
      });
    }
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [points.length, range, zone]);

  const money = (value: number | null) =>
    value == null ? "—" : formatPrice(value, quote.currency, quote.instrument, quote.decimals);

  const stats: [string, string][] = [
    ["Ouverture", money(series?.open ?? null)],
    ["Vol.", formatVolume(quote.volume)],
    ["H 52 sem.", money(quote.fiftyTwoWeekHigh)],
    ["Rendement", formatYield(series?.dividendYield ?? null)],
    ["Max.", money(quote.dayHigh)],
    ["PER", formatRatio(series?.pe ?? null)],
    ["B 52 sem.", money(quote.fiftyTwoWeekLow)],
    ["Bêta", formatRatio(series?.beta ?? null)],
    ["Min.", money(quote.dayLow)],
    ["Cap. bours.", formatCap(series?.marketCap ?? null)],
    ["Vol. moyen", formatVolume(series?.averageVolume ?? null)],
    ["BPA", money(series?.eps ?? null)],
  ];

  return (
    <div className="flex h-full min-h-0 flex-col px-[4vw] py-[2.5vh]" data-testid="detail">
      <header className="flex items-center justify-between gap-3">
        <TvButton variant="secondary" focused={zone === "back"} onClick={onBack}>
          Favoris
        </TvButton>
        <TvButton focused={zone === "sleep"} onClick={onSleep}>
          Spectacle
        </TvButton>
      </header>

      <div className="mt-3 flex flex-wrap items-end justify-between gap-x-6 gap-y-2">
        <div className="min-w-0">
          <div className="flex flex-wrap items-baseline gap-x-3">
            <h1 className="text-4xl font-semibold tracking-tight md:text-6xl">{quote.symbol}</h1>
            <p className="truncate text-lg text-white/80 md:text-2xl">{quote.name}</p>
          </div>
          <p className="mt-1 text-sm text-white/45">
            {[quote.exchange, quote.currency].filter(Boolean).join(" · ")}
            {now ? ` · ${sessionLabel(quote.symbol, now)}` : ""}
          </p>
        </div>
        <div className="text-right">
          <p className="text-[clamp(2.2rem,4.5vw,4rem)] leading-none font-medium tabular-nums tracking-tight">
            {formatPrice(quote.price, quote.currency, quote.instrument, quote.decimals)}
          </p>
          <p className="mt-2 flex items-center justify-end gap-2">
            <PercentPill value={percent} />
            <span className="text-sm text-white/50">{RANGE_PHRASE[range]}</span>
          </p>
        </div>
      </div>

      <div className="relative mt-2 min-h-[180px] flex-1">
        {points.length >= 2 ? (
          <MarketChart
            points={points}
            positive={change >= 0}
            baseline={range === "1d" ? quote.previousClose : null}
            axis={axisMode(range)}
            scrubIndex={scrubIndex}
          />
        ) : (
          <div className="flex h-full items-center text-lg text-white/50">
            {status === "error" ? "Graphique indisponible." : "Tracé du graphique…"}
          </div>
        )}
      </div>

      <div className="mt-2 flex gap-1 overflow-x-auto py-1">
        {RANGE_KEYS.map((key) => (
          <button
            key={key}
            type="button"
            onClick={() => onRange(key)}
            className={cn(
              "shrink-0 rounded-full px-3 py-1.5 text-sm font-medium",
              key === range ? "bg-white text-black" : "text-white/65",
            )}
          >
            {RANGE_SHORT[key]}
          </button>
        ))}
      </div>

      <dl className="mt-3 grid grid-cols-2 gap-x-6 gap-y-3 text-sm sm:grid-cols-4">
        {stats.map(([label, value]) => (
          <div key={label}>
            <dt className="text-white/40">{label}</dt>
            <dd className="mt-0.5 tabular-nums text-white/95">{value}</dd>
          </div>
        ))}
      </dl>

      <div className="mt-3 flex items-center justify-between gap-3">
        <p className="hidden text-sm text-white/40 md:block">← → curseur ou période · ↑↓ actions · Échap favoris</p>
        <TvButton variant="destructive" focused={zone === "remove"} onClick={onRemove}>
          Retirer des favoris
        </TvButton>
      </div>
    </div>
  );
}

function chartPoints(
  quote: Quote,
  range: RangeKey,
  points: { time: number; close: number }[],
  candles: { time: number; close: number; volume: number | null }[],
): MarketPoint[] {
  if (candles.length >= 2) {
    return candles.map((candle) => ({ time: candle.time, close: candle.close, volume: candle.volume }));
  }
  if (points.length >= 2) {
    return points.map((point) => ({ time: point.time, close: point.close, volume: null }));
  }
  if (range === "1d" && quote.sparkline.length >= 2) {
    return quote.sparkline.map((close, index) => ({
      time: quote.sparkTimes[index] ?? index,
      close,
      volume: null,
    }));
  }
  return [];
}
