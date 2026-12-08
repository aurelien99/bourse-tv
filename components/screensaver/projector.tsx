import { formatPercent, formatPrice, toneClass, toneColor, toneOf } from "@/lib/format";
import type { Quote } from "@/lib/types";

export function Projector({ quote }: { quote: Quote }) {
  const tone = toneOf(quote.change);
  return (
    <div className="relative h-full w-full overflow-hidden bg-black">
      <div
        className="animate-drift pointer-events-none absolute top-1/2 left-1/2 h-[55%] w-[55%] -translate-x-1/2 -translate-y-1/2 rounded-full opacity-50 blur-3xl"
        style={{ background: toneColor(tone) }}
      />
      <p className="absolute top-[8vh] left-[6vw] text-[clamp(1.2rem,2vw,1.8rem)] text-white/70">{quote.name}</p>
      <div className="animate-ken flex h-full items-center justify-center px-[4vw]">
        <p className="text-center text-[clamp(5rem,15vw,14rem)] leading-none font-medium tabular-nums tracking-tight">
          {formatPrice(quote.price, quote.currency, quote.instrument, quote.decimals)}
        </p>
      </div>
      <p className={`absolute bottom-[8vh] left-[6vw] text-[clamp(1.8rem,3.4vw,3.4rem)] tabular-nums ${toneClass(tone)}`}>
        {formatPercent(quote.changePercent)}
      </p>
    </div>
  );
}
