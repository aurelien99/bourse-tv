"use client";

import { useEffect } from "react";
import { MarketChart } from "@/components/charts/market-chart";
import { Sparkline } from "@/components/charts/sparkline";
import { Mark } from "@/components/boot-screen";
import { ParisClock } from "@/components/clock";
import { TvButton } from "@/components/tv-button";
import { PercentPill } from "@/components/percent-pill";
import { formatPrice, formatVolume } from "@/lib/format";
import { marketSummary, sessionLabel } from "@/lib/sessions";
import type { Quote, QuoteSource } from "@/lib/types";
import { cn } from "@/lib/utils";

type HomeZone = "add" | "sleep" | "list";

export function HomeScreen({
  symbols,
  quotes,
  focusIndex,
  zone,
  source,
  status,
  now,
  onFocus,
  onOpen,
  onAdd,
  onSleep,
  onRetry,
}: {
  symbols: readonly string[];
  quotes: Quote[];
  focusIndex: number;
  zone: HomeZone;
  source: QuoteSource;
  status: "ready" | "loading" | "error";
  now: Date | null;
  onFocus: (index: number) => void;
  onOpen: (index: number) => void;
  onAdd: () => void;
  onSleep: () => void;
  onRetry: () => void;
}) {
  const bySymbol = new Map(quotes.map((quote) => [quote.symbol, quote]));
  const activeSymbol = symbols[focusIndex] ?? symbols[0];
  const active = activeSymbol ? bySymbol.get(activeSymbol) : undefined;

  useEffect(() => {
    if (!activeSymbol || zone !== "list") return;
    document.querySelector(`[data-symbol="${CSS.escape(activeSymbol)}"]`)?.scrollIntoView({ block: "nearest" });
  }, [activeSymbol, zone]);

  return (
    <div className="flex h-full min-h-0 flex-col">
      <header className="flex flex-wrap items-center justify-between gap-4 px-[4vw] pt-[3vh]">
        <div className="flex items-center gap-3">
          <Mark />
          <div>
            <h1 className="text-3xl font-medium tracking-tight md:text-4xl">Bourse</h1>
            <p className="text-sm text-white/55 md:text-base">{now ? marketSummary(symbols, now) : "Salon"}</p>
          </div>
          {source === "yahoo" ? null : (
            <span
              className="rounded-full bg-white/10 px-3 py-1 text-xs text-white/80"
              title="Ces chiffres sont illustratifs, le temps que les cours en direct répondent."
            >
              {source === "sample" ? "Données d'exemple" : "Cours incomplets"}
            </span>
          )}
        </div>
        <div className="flex items-center gap-3">
          <div className="hidden sm:block">
            <ParisClock now={now} />
          </div>
          <TvButton variant="secondary" focused={zone === "add"} onClick={onAdd}>
            Ajouter
          </TvButton>
          <TvButton focused={zone === "sleep"} onClick={onSleep}>
            Spectacle
          </TvButton>
        </div>
      </header>

      <div className="mt-4 flex min-h-0 flex-1 flex-col gap-2 lg:flex-row">
        <section className="order-2 flex min-h-0 flex-1 flex-col lg:order-1 lg:w-[46%] lg:max-w-[760px]">
          <div className="flex items-baseline justify-between px-[4vw] pb-2">
            <h2 className="text-lg text-white/70">Favoris</h2>
            <p className="text-sm text-white/40">
              {symbols.length === 1 ? "1 valeur" : `${symbols.length} valeurs`}
            </p>
          </div>
          {symbols.length === 0 ? (
            <div className="flex flex-1 flex-col justify-center px-[4vw]">
              <p className="text-3xl font-medium tracking-tight">Aucun favori</p>
              <p className="mt-3 max-w-md text-lg text-white/60">
                Ajoutez une valeur pour habiller l’écran.
              </p>
            </div>
          ) : (
            <div className="min-h-0 flex-1 overflow-y-auto px-[3vw] pb-4 [scrollbar-width:thin]">
              <div role="listbox" aria-label="Favoris" className="flex flex-col gap-1">
                {symbols.map((symbol, index) => {
                  const quote = bySymbol.get(symbol);
                  const focused = zone === "list" && index === focusIndex;
                  return (
                    <button
                      key={symbol}
                      type="button"
                      role="option"
                      aria-selected={focused}
                      data-symbol={symbol}
                      data-testid="watch-row"
                      onMouseEnter={() => onFocus(index)}
                      onClick={() => onOpen(index)}
                      className={cn(
                        "grid grid-cols-[minmax(0,1fr)_auto_auto] items-center gap-3 rounded-2xl px-3 py-3 text-left transition duration-200 sm:gap-4 sm:px-4",
                        focused && "bg-[#1c1c1e] shadow-[0_0_0_2px_#0a84ff]",
                      )}
                    >
                      {quote ? <QuoteRow quote={quote} /> : <SkeletonRow symbol={symbol} loading={status !== "error"} />}
                    </button>
                  );
                })}
              </div>
              {status === "error" ? (
                <div className="mt-4 flex items-center gap-3 px-2">
                  <p className="text-sm text-white/60">Les cours ne répondent pas.</p>
                  <TvButton variant="secondary" onClick={onRetry}>
                    Réessayer
                  </TvButton>
                </div>
              ) : null}
            </div>
          )}
        </section>

        <section className="order-1 flex max-h-[42vh] min-h-[220px] flex-col px-[4vw] lg:order-2 lg:max-h-none lg:min-h-0 lg:flex-1 lg:pr-[4vw] lg:pl-0">
          {active ? <Preview quote={active} now={now} /> : <PreviewEmpty status={status} onRetry={onRetry} />}
        </section>
      </div>

      <footer className="flex items-center justify-between px-[4vw] py-3 text-sm text-white/40">
        <p className="hidden md:block">↑↓ parcourir · OK ouvrir · ← → Ajouter ou Spectacle</p>
        <p className="md:hidden">Touchez une valeur, ou lancez le spectacle.</p>
      </footer>
    </div>
  );
}

function QuoteRow({ quote }: { quote: Quote }) {
  return (
    <>
      <span className="min-w-0">
        <span className="block truncate text-lg font-semibold tracking-tight md:text-xl">{quote.symbol}</span>
        <span className="block truncate text-sm text-white/50">{quote.name}</span>
      </span>
      <Sparkline values={quote.sparkline} positive={quote.change >= 0} />
      <span className="flex flex-col items-end gap-1 text-right">
        <span className="text-lg font-medium tabular-nums tracking-tight md:text-xl">
          {formatPrice(quote.price, quote.currency, quote.instrument, quote.decimals)}
        </span>
        <PercentPill value={quote.changePercent} />
      </span>
    </>
  );
}

function SkeletonRow({ symbol, loading }: { symbol: string; loading: boolean }) {
  return (
    <>
      <span className="min-w-0">
        <span className="block text-lg font-semibold">{symbol}</span>
        <span className="mt-1 block h-3 w-24 rounded bg-white/10" />
      </span>
      <span className="h-9 w-16 rounded bg-white/5 sm:w-28" />
      <span className="text-right text-sm text-white/40">{loading ? "…" : "—"}</span>
    </>
  );
}

function Preview({ quote, now }: { quote: Quote; now: Date | null }) {
  const points = quote.sparkline.map((close, index) => ({
    time: quote.sparkTimes[index] ?? index,
    close,
    volume: null,
  }));
  return (
    <div className="flex h-full min-h-0 flex-col" data-testid="preview">
      <div className="flex items-start justify-between gap-3">
        <div className="min-w-0">
          <h2 className="truncate text-3xl font-semibold tracking-tight md:text-5xl">{quote.symbol}</h2>
          <p className="truncate text-base text-white/75 md:text-lg">{quote.name}</p>
          <p className="mt-1 text-sm text-white/45">
            {[quote.exchange, quote.currency].filter(Boolean).join(" · ")}
            {now ? ` · ${sessionLabel(quote.symbol, now)}` : ""}
          </p>
        </div>
        <div className="text-right">
          <p className="text-3xl font-medium tabular-nums tracking-tight md:text-5xl">
            {formatPrice(quote.price, quote.currency, quote.instrument, quote.decimals)}
          </p>
          <p className="mt-2 flex items-center justify-end gap-2">
            <PercentPill value={quote.changePercent} />
            <span className="text-sm text-white/50">Aujourd&apos;hui</span>
          </p>
        </div>
      </div>
      <div className="mt-3 min-h-[120px] flex-1">
        <MarketChart points={points} positive={quote.change >= 0} baseline={quote.previousClose} axis="intraday" />
      </div>
      <dl className="mt-3 grid grid-cols-2 gap-3 text-sm sm:grid-cols-4">
        <Stat label="Max." value={quote.dayHigh == null ? "—" : formatPrice(quote.dayHigh, quote.currency, quote.instrument, quote.decimals)} />
        <Stat label="Min." value={quote.dayLow == null ? "—" : formatPrice(quote.dayLow, quote.currency, quote.instrument, quote.decimals)} />
        <Stat label="Vol." value={formatVolume(quote.volume)} />
        <Stat label="Clôture préc." value={formatPrice(quote.previousClose, quote.currency, quote.instrument, quote.decimals)} />
      </dl>
    </div>
  );
}

function Stat({ label, value }: { label: string; value: string }) {
  return (
    <div>
      <dt className="text-white/40">{label}</dt>
      <dd className="mt-1 tabular-nums text-white/90">{value}</dd>
    </div>
  );
}

function PreviewEmpty({ status, onRetry }: { status: "ready" | "loading" | "error"; onRetry: () => void }) {
  return (
    <div className="flex h-full flex-col justify-end pb-6">
      <p className="text-3xl font-medium tracking-tight">
        {status === "error" ? "Cours indisponibles" : "En attente d'une valeur"}
      </p>
      {status === "error" ? (
        <TvButton className="mt-4 w-fit" variant="secondary" onClick={onRetry}>
          Réessayer
        </TvButton>
      ) : null}
    </div>
  );
}
