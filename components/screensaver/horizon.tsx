import { AreaChart } from "@/components/charts/area-chart";
import { formatPercent, formatPrice, formatSigned, toneClass, toneColor, toneOf } from "@/lib/format";
import type { Quote } from "@/lib/types";

export function Horizon({ quote }: { quote: Quote }) {
  const tone = toneOf(quote.change);
  return (
    <div className="relative h-full w-full overflow-hidden bg-black">
      <div
        className="animate-drift pointer-events-none absolute -inset-[20%] opacity-70"
        style={{ background: `radial-gradient(closest-side, ${toneColor(tone)}66, transparent 70%)` }}
      />
      <div className="relative z-10 flex h-full flex-col px-[6vw] pt-[8vh] pb-[40%]">
        <div>
          <p className="text-[clamp(1.5rem,2.6vw,2.4rem)] text-white/85">{quote.name}</p>
          <p className="mt-1 text-sm tracking-[0.2em] text-white/40">{quote.symbol}</p>
        </div>
        <div className="mt-auto">
          <p className="text-[clamp(4.2rem,9vw,8.8rem)] leading-none font-medium tabular-nums tracking-tight">
            {formatPrice(quote.price, quote.currency, quote.instrument, quote.decimals)}
          </p>
          <p className={`mt-4 text-[clamp(1.5rem,2.8vw,2.8rem)] tabular-nums ${toneClass(tone)}`}>
            {formatSigned(quote.change, quote.decimals)}
            <span className="ml-4">{formatPercent(quote.changePercent)}</span>
          </p>
        </div>
      </div>
      <div className="absolute inset-x-0 bottom-0 h-[36%]">
        <AreaChart values={quote.sparkline} baseline={quote.previousClose} positive={quote.change >= 0} />
      </div>
    </div>
  );
}
