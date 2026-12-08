import { Sparkline } from "@/components/charts/sparkline";
import { formatPercent, formatPrice, toneClass, toneOf } from "@/lib/format";
import type { Quote } from "@/lib/types";
import { cn } from "@/lib/utils";

export function Mosaic({ quotes, featured }: { quotes: Quote[]; featured: number }) {
  const lead = quotes.length > 1 ? featured % quotes.length : 0;
  return (
    <div className="grid h-full w-full grid-cols-2 content-stretch gap-2 p-[3.5vh] md:grid-cols-4 md:gap-3">
      {quotes.map((quote, index) => {
        const tone = toneOf(quote.change);
        const active = index === lead;
        return (
          <article
            key={quote.symbol}
            className={cn(
              "flex min-h-0 flex-col justify-between rounded-[22px] bg-white/[0.045] p-3 md:p-4",
              active && "bg-white/[0.09] ring-1 ring-white/30",
            )}
          >
            <div className="min-w-0">
              <p className="truncate text-sm text-white/50">{quote.name}</p>
              <p className="truncate text-lg font-semibold tracking-tight md:text-2xl">{quote.symbol}</p>
            </div>
            <Sparkline values={quote.sparkline} positive={quote.change >= 0} className="my-2 w-full" />
            <div>
              <p className={cn("text-xl font-medium tabular-nums md:text-3xl", toneClass(tone))}>
                {formatPercent(quote.changePercent)}
              </p>
              <p className="text-sm tabular-nums text-white/70">
                {formatPrice(quote.price, quote.currency, quote.instrument, quote.decimals)}
              </p>
            </div>
          </article>
        );
      })}
    </div>
  );
}
