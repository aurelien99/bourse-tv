"use client";

import { CandleChart } from "@/components/charts/candle-chart";
import { useChart } from "@/components/market-data";
import { formatPercent, formatPrice, toneClass, toneOf } from "@/lib/format";
import type { Quote } from "@/lib/types";

export function Candles({ quote }: { quote: Quote }) {
  const { series, status } = useChart(quote.symbol, "6mo");
  const tone = toneOf(quote.change);
  return (
    <div className="relative h-full w-full overflow-hidden bg-black">
      <div className="absolute inset-x-[4vw] top-[8vh] bottom-[24vh]">
        {series && series.candles.length >= 2 ? (
          <CandleChart candles={series.candles} />
        ) : (
          <div className="flex h-full items-end">
            <div className="h-1 w-full animate-pulse bg-white/15" />
            <span className="sr-only">{status === "error" ? "Graphique indisponible" : "Chargement"}</span>
          </div>
        )}
      </div>
      <div className="absolute inset-x-0 bottom-0 bg-gradient-to-t from-black to-transparent px-[6vw] pt-20 pb-[7vh]">
        <p className="text-sm tracking-[0.18em] text-white/45">{quote.symbol} · 6 mois</p>
        <div className="mt-2 flex flex-wrap items-end justify-between gap-4">
          <h2 className="text-[clamp(2rem,4vw,4rem)] leading-none font-medium tracking-tight">{quote.name}</h2>
          <div className="text-right">
            <p className="text-[clamp(1.8rem,3vw,3rem)] leading-none font-medium tabular-nums">
              {formatPrice(quote.price, quote.currency, quote.instrument, quote.decimals)}
            </p>
            <p className={`mt-2 text-xl tabular-nums ${toneClass(tone)}`}>{formatPercent(quote.changePercent)}</p>
          </div>
        </div>
      </div>
    </div>
  );
}
