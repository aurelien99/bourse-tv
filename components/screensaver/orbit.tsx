import { formatPercent, toneClass, toneColor, toneOf } from "@/lib/format";
import type { Quote } from "@/lib/types";

export function Orbit({ quotes }: { quotes: Quote[] }) {
  const lead = quotes.reduce<Quote | null>((best, quote) => {
    if (!best || Math.abs(quote.changePercent) > Math.abs(best.changePercent)) return quote;
    return best;
  }, null);

  return (
    <div className="relative h-full w-full overflow-hidden bg-black">
      {quotes.map((quote, index) => {
        const angle = (index / quotes.length) * Math.PI * 2 - Math.PI / 2;
        const solo = quotes.length === 1;
        const x = solo ? 50 : 50 + Math.cos(angle) * 33;
        const y = solo ? 46 : 50 + Math.sin(angle) * 30;
        const tone = toneOf(quote.change);
        const size = 68 + Math.min(Math.abs(quote.changePercent), 7) * 14;
        const featured = quote.symbol === lead?.symbol;
        return (
          <div
            key={quote.symbol}
            className="animate-floaty absolute text-center"
            style={{
              left: `${x}%`,
              top: `${y}%`,
              animationDuration: `${7 + (index % 4)}s`,
              animationDelay: `${index * 0.45}s`,
            }}
          >
            <div
              className="mx-auto rounded-full"
              style={{
                width: size,
                height: size,
                background: `radial-gradient(circle at 35% 30%, #ffffff55, ${toneColor(tone)} 42%, transparent 70%)`,
                boxShadow: `0 0 40px ${toneColor(tone)}88`,
              }}
            />
            <p className={`mt-2 font-medium tracking-tight ${featured ? "text-2xl" : "text-base"}`}>{quote.symbol}</p>
            <p className={`tabular-nums ${toneClass(tone)}`}>{formatPercent(quote.changePercent)}</p>
          </div>
        );
      })}
    </div>
  );
}
