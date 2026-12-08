import { AreaChart } from "@/components/charts/area-chart";
import { formatPercent, formatPrice, toneClass, toneOf } from "@/lib/format";
import type { Quote } from "@/lib/types";

export function Slideshow({ quote }: { quote: Quote }) {
  const tone = toneOf(quote.change);
  return (
    <div className="relative h-full w-full overflow-hidden bg-black">
      <div className="absolute inset-x-[5vw] top-[10vh] bottom-[28vh]">
        <AreaChart values={quote.sparkline} positive={quote.change >= 0} marker />
      </div>
      <div className="absolute inset-x-0 bottom-0 bg-gradient-to-t from-black via-black/85 to-transparent px-[6vw] pt-28 pb-[7vh]">
        <p className="text-sm tracking-[0.18em] text-white/45">{quote.symbol}</p>
        <div className="mt-2 flex flex-wrap items-end justify-between gap-4">
          <h2 className="text-[clamp(2rem,4vw,4.2rem)] leading-none font-medium tracking-tight">{quote.name}</h2>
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
