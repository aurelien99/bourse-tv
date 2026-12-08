"use client";

import { useEffect, useState } from "react";
import type { ChartSeries, Quote, QuoteResponse, QuoteSource, RangeKey } from "@/lib/types";

function isQuoteResponse(value: unknown): value is QuoteResponse {
  if (typeof value !== "object" || value === null) return false;
  const body = value as Partial<QuoteResponse>;
  return (
    Array.isArray(body.quotes) &&
    (body.source === "yahoo" || body.source === "sample" || body.source === "mixed")
  );
}

function isChart(value: unknown): value is ChartSeries {
  if (typeof value !== "object" || value === null) return false;
  const body = value as Partial<ChartSeries>;
  return typeof body.symbol === "string" && Array.isArray(body.points) && Array.isArray(body.candles);
}

export function useQuotes(symbols: readonly string[], initial: QuoteResponse) {
  const key = symbols.join(",");
  const [quotes, setQuotes] = useState<Quote[]>(initial.quotes);
  const [source, setSource] = useState<QuoteSource>(initial.source);
  const [failedKey, setFailedKey] = useState<string | null>(null);
  const [nonce, setNonce] = useState(0);
  const covered =
    key.length === 0 || symbols.every((symbol) => quotes.some((quote) => quote.symbol === symbol));
  const status: "ready" | "loading" | "error" =
    covered ? "ready" : failedKey === key ? "error" : "loading";

  useEffect(() => {
    if (key.length === 0) return;
    let cancelled = false;

    async function load() {
      try {
        const response = await fetch(`/api/quotes?symbols=${encodeURIComponent(key)}`, {
          cache: "no-store",
        });
        if (!response.ok) throw new Error("quotes");
        const body: unknown = await response.json();
        if (!isQuoteResponse(body)) throw new Error("shape");
        if (cancelled) return;
        setQuotes(body.quotes);
        setSource(body.source);
        setFailedKey(null);
      } catch {
        if (!cancelled) setFailedKey(key);
      }
    }

    void load();
    const timer = window.setInterval(() => {
      if (!document.hidden) void load();
    }, 30_000);
    return () => {
      cancelled = true;
      window.clearInterval(timer);
    };
  }, [key, nonce]);

  return {
    quotes: key.length === 0 ? [] : quotes,
    source,
    status,
    retry: () => setNonce((value) => value + 1),
  };
}

const charts = new Map<string, ChartSeries>();

export function useChart(symbol: string | null, range: RangeKey) {
  const cacheKey = symbol ? `${symbol}:${range}` : "";
  const cached = cacheKey ? (charts.get(cacheKey) ?? null) : null;
  const [fetched, setFetched] = useState<{ key: string; series: ChartSeries } | null>(null);
  const [failedKey, setFailedKey] = useState<string | null>(null);
  const series = cached ?? (fetched?.key === cacheKey ? fetched.series : null);
  const status: "idle" | "loading" | "ready" | "error" = !symbol
    ? "idle"
    : series
      ? "ready"
      : failedKey === cacheKey
        ? "error"
        : "loading";

  useEffect(() => {
    if (!symbol || cached) return;
    let cancelled = false;
    fetch(`/api/chart?symbol=${encodeURIComponent(symbol)}&range=${range}`, { cache: "no-store" })
      .then(async (response) => {
        if (!response.ok) throw new Error("chart");
        const body: unknown = await response.json();
        if (!isChart(body) || body.symbol !== symbol) throw new Error("shape");
        return body;
      })
      .then((body) => {
        charts.set(cacheKey, body);
        if (!cancelled) setFetched({ key: cacheKey, series: body });
      })
      .catch(() => {
        if (!cancelled) setFailedKey(cacheKey);
      });
    return () => {
      cancelled = true;
    };
  }, [cacheKey, cached, range, symbol]);

  return { series, status };
}
