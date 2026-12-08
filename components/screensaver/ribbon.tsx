import { formatPercent, formatPrice, toneClass, toneOf } from "@/lib/format";
import type { Quote } from "@/lib/types";

export function Ribbon({ quotes }: { quotes: Quote[] }) {
  return (
    <div className="flex h-full w-full flex-col justify-center gap-[6vh] overflow-hidden bg-black">
      <Lane quotes={quotes} duration="42s" reverse={false} className="text-[clamp(2rem,4.6vw,4.4rem)]" />
      <Lane quotes={quotes} duration="68s" reverse className="text-[clamp(1.3rem,2.4vw,2.2rem)] opacity-80" />
      <Lane quotes={quotes} duration="36s" reverse={false} className="text-[clamp(1rem,1.6vw,1.5rem)] opacity-55" />
    </div>
  );
}

function Lane({
  quotes,
  duration,
  reverse,
  className,
}: {
  quotes: Quote[];
  duration: string;
  reverse: boolean;
  className: string;
}) {
  const base = quotes.length === 0 ? [] : repeat(reverse ? [...quotes].reverse() : quotes, 8);
  const sequence = [...base, ...base];
  return (
    <div className="overflow-hidden">
      <div className={`animate-marquee flex w-max items-baseline ${className}`} style={{ animationDuration: duration }}>
        {sequence.map((quote, index) => {
          const tone = toneOf(quote.change);
          return (
            <span key={`${quote.symbol}-${index}`} className="flex items-baseline gap-5 px-8 md:gap-8 md:px-12">
              <span className="font-medium tracking-tight">{quote.symbol}</span>
              <span className="tabular-nums text-white/75">
                {formatPrice(quote.price, quote.currency, quote.instrument, quote.decimals)}
              </span>
              <span className={`tabular-nums ${toneClass(tone)}`}>{formatPercent(quote.changePercent)}</span>
            </span>
          );
        })}
      </div>
    </div>
  );
}

function repeat(quotes: Quote[], minimum: number): Quote[] {
  if (quotes.length === 0) return [];
  const copies = Math.max(1, Math.ceil(minimum / quotes.length));
  return Array.from({ length: copies }, () => quotes).flat();
}
