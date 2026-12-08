import { sampleChart, sampleQuote } from "@/lib/fallback";
import { downsample } from "@/lib/geometry";
import { RANGE_QUERY } from "@/lib/ranges";
import { sourceOf } from "@/lib/format";
import type {
  Candle,
  ChartSeries,
  Instrument,
  Quote,
  QuoteResponse,
  RangeKey,
  SearchHit,
  SearchKind,
  SearchResponse,
} from "@/lib/types";

const USER_AGENT =
  "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36";

type CacheEntry<T> = { at: number; value: T };

const memory = new Map<string, CacheEntry<unknown>>();

function readCache<T>(key: string, ttlMs: number): T | null {
  const hit = memory.get(key);
  if (!hit) return null;
  if (Date.now() - hit.at > ttlMs) return null;
  return hit.value as T;
}

function writeCache<T>(key: string, value: T): void {
  memory.set(key, { at: Date.now(), value });
}

async function yahooJson(url: URL): Promise<unknown> {
  const response = await fetch(url, {
    headers: { Accept: "application/json", "User-Agent": USER_AGENT },
    cache: "no-store",
    signal: AbortSignal.timeout(8000),
  });
  if (!response.ok) throw new Error("yahoo");
  return response.json();
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null;
}

function num(value: unknown): number | null {
  return typeof value === "number" && Number.isFinite(value) ? value : null;
}

function mapInstrument(value: unknown): Instrument {
  if (value === "EQUITY") return "EQUITY";
  if (value === "INDEX") return "INDEX";
  if (value === "ETF") return "ETF";
  return "OTHER";
}

function decimalsFor(price: number, hint: number | null): number {
  if (hint != null && hint >= 0 && hint <= 6) return hint;
  if (Math.abs(price) < 1) return 4;
  return 2;
}

type ClosePoint = { time: number; close: number };

function closePoints(times: unknown, closes: unknown): ClosePoint[] {
  if (!Array.isArray(times) || !Array.isArray(closes)) return [];
  const points: ClosePoint[] = [];
  const length = Math.min(times.length, closes.length);
  for (let index = 0; index < length; index += 1) {
    const time = times[index];
    const close = closes[index];
    if (typeof time === "number" && typeof close === "number" && Number.isFinite(close)) {
      points.push({ time, close });
    }
  }
  return points;
}

function quoteFromMeta(meta: Record<string, unknown>, points: ClosePoint[], sample: boolean): Quote | null {
  const symbol = typeof meta.symbol === "string" ? meta.symbol : null;
  const price = num(meta.regularMarketPrice) ?? points.at(-1)?.close ?? null;
  if (!symbol || price == null) return null;
  const previous = num(meta.previousClose) ?? num(meta.chartPreviousClose) ?? price;
  const change = price - previous;
  const trimmed = downsample(points, 80);
  return {
    symbol,
    name: (typeof meta.shortName === "string" && meta.shortName) || (typeof meta.longName === "string" && meta.longName) || symbol,
    exchange: (typeof meta.fullExchangeName === "string" && meta.fullExchangeName) || (typeof meta.exchangeName === "string" && meta.exchangeName) || "",
    currency: typeof meta.currency === "string" ? meta.currency : "USD",
    instrument: mapInstrument(meta.instrumentType),
    price,
    previousClose: previous,
    change,
    changePercent: previous ? (change / previous) * 100 : 0,
    dayHigh: num(meta.regularMarketDayHigh),
    dayLow: num(meta.regularMarketDayLow),
    volume: num(meta.regularMarketVolume),
    fiftyTwoWeekHigh: num(meta.fiftyTwoWeekHigh),
    fiftyTwoWeekLow: num(meta.fiftyTwoWeekLow),
    decimals: decimalsFor(price, num(meta.priceHint)),
    sparkline: trimmed.map((point) => point.close),
    sparkTimes: trimmed.map((point) => point.time),
    marketTime: num(meta.regularMarketTime),
    sample,
  };
}

function sparkQuotes(payload: unknown): Quote[] {
  if (!isRecord(payload) || !isRecord(payload.spark) || !Array.isArray(payload.spark.result)) return [];
  const quotes: Quote[] = [];
  for (const item of payload.spark.result) {
    if (!isRecord(item) || !Array.isArray(item.response)) continue;
    const response = item.response[0];
    if (!isRecord(response) || !isRecord(response.meta)) continue;
    const indicators = isRecord(response.indicators) ? response.indicators : null;
    const quote = indicators && Array.isArray(indicators.quote) ? indicators.quote[0] : null;
    const closes = isRecord(quote) ? quote.close : [];
    const built = quoteFromMeta(response.meta, closePoints(response.timestamp, closes), false);
    if (built) quotes.push(built);
  }
  return quotes;
}

async function fetchSpark(symbols: readonly string[]): Promise<Quote[]> {
  const url = new URL("https://query1.finance.yahoo.com/v7/finance/spark");
  url.searchParams.set("symbols", symbols.join(","));
  url.searchParams.set("range", "1d");
  url.searchParams.set("interval", "5m");
  const payload = await yahooJson(url);
  return sparkQuotes(payload);
}

type Fundamentals = {
  open: number | null;
  marketCap: number | null;
  pe: number | null;
  eps: number | null;
  beta: number | null;
  dividendYield: number | null;
  averageVolume: number | null;
};

const EMPTY_FUNDAMENTALS: Fundamentals = {
  open: null,
  marketCap: null,
  pe: null,
  eps: null,
  beta: null,
  dividendYield: null,
  averageVolume: null,
};

let yahooAuthCache: { cookie: string; crumb: string; at: number } | null = null;
let fundamentalsPausedUntil = 0;

function cookieHeader(response: Response): string {
  const headers = response.headers as Headers & { getSetCookie?: () => string[] };
  const list = typeof headers.getSetCookie === "function" ? headers.getSetCookie() : [];
  if (list.length > 0) return list.map((item) => item.split(";")[0] ?? "").filter(Boolean).join("; ");
  const single = response.headers.get("set-cookie");
  return single ? (single.split(";")[0] ?? "") : "";
}

function rawNum(value: unknown): number | null {
  if (typeof value === "number" && Number.isFinite(value)) return value;
  if (isRecord(value)) return num(value.raw);
  return null;
}

async function yahooAuth(): Promise<{ cookie: string; crumb: string } | null> {
  if (yahooAuthCache && Date.now() - yahooAuthCache.at < 30 * 60_000) return yahooAuthCache;
  if (Date.now() < fundamentalsPausedUntil) return null;
  try {
    const seed = await fetch("https://fc.yahoo.com", {
      headers: { "User-Agent": USER_AGENT },
      redirect: "manual",
      signal: AbortSignal.timeout(8000),
    });
    const cookie = cookieHeader(seed);
    if (!cookie) return null;
    const crumbResponse = await fetch("https://query1.finance.yahoo.com/v1/test/getcrumb", {
      headers: { "User-Agent": USER_AGENT, Cookie: cookie, Accept: "text/plain" },
      signal: AbortSignal.timeout(8000),
    });
    if (crumbResponse.status === 429) {
      fundamentalsPausedUntil = Date.now() + 60_000;
      return null;
    }
    if (!crumbResponse.ok) return null;
    const crumb = (await crumbResponse.text()).trim();
    if (!crumb || crumb.includes("<") || crumb.includes(" ")) return null;
    yahooAuthCache = { cookie, crumb, at: Date.now() };
    return yahooAuthCache;
  } catch {
    return null;
  }
}

async function readFundamentals(symbol: string): Promise<Fundamentals> {
  const key = `fund:${symbol}`;
  const cached = readCache<Fundamentals>(key, 10 * 60_000);
  if (cached) return cached;
  if (Date.now() < fundamentalsPausedUntil) return EMPTY_FUNDAMENTALS;
  try {
    const auth = await yahooAuth();
    if (!auth) return EMPTY_FUNDAMENTALS;
    const url = new URL(`https://query1.finance.yahoo.com/v10/finance/quoteSummary/${encodeURIComponent(symbol)}`);
    url.searchParams.set("modules", "price,summaryDetail,defaultKeyStatistics");
    url.searchParams.set("crumb", auth.crumb);
    const response = await fetch(url, {
      headers: { Accept: "application/json", "User-Agent": USER_AGENT, Cookie: auth.cookie },
      cache: "no-store",
      signal: AbortSignal.timeout(8000),
    });
    if (response.status === 429 || response.status === 401) {
      fundamentalsPausedUntil = Date.now() + 60_000;
      yahooAuthCache = null;
      return EMPTY_FUNDAMENTALS;
    }
    if (!response.ok) return EMPTY_FUNDAMENTALS;
    const payload: unknown = await response.json();
    const result =
      isRecord(payload) && isRecord(payload.quoteSummary) && Array.isArray(payload.quoteSummary.result)
        ? payload.quoteSummary.result[0]
        : null;
    if (!isRecord(result)) return EMPTY_FUNDAMENTALS;
    const price = isRecord(result.price) ? result.price : {};
    const detail = isRecord(result.summaryDetail) ? result.summaryDetail : {};
    const stats = isRecord(result.defaultKeyStatistics) ? result.defaultKeyStatistics : {};
    const fundamentals: Fundamentals = {
      open: rawNum(price.regularMarketOpen),
      marketCap: rawNum(price.marketCap),
      pe: rawNum(detail.trailingPE) ?? rawNum(stats.trailingPE),
      eps: rawNum(stats.trailingEps),
      beta: rawNum(detail.beta) ?? rawNum(stats.beta),
      dividendYield: rawNum(detail.dividendYield) ?? rawNum(detail.trailingAnnualDividendYield),
      averageVolume: rawNum(detail.averageVolume) ?? rawNum(detail.averageDailyVolume10Day),
    };
    writeCache(key, fundamentals);
    return fundamentals;
  } catch {
    return EMPTY_FUNDAMENTALS;
  }
}

function sessionOpen(candles: Candle[], range: RangeKey): number | null {
  if (candles.length === 0) return null;
  if (range === "1d" || range === "5d") return candles[0]?.open ?? null;
  return candles[candles.length - 1]?.open ?? null;
}

function meanVolume(candles: Candle[], range: RangeKey): number | null {
  if (range === "1d" || range === "5d") return null;
  const volumes = candles.flatMap((candle) => (candle.volume != null && candle.volume > 0 ? [candle.volume] : []));
  if (volumes.length === 0) return null;
  return volumes.reduce((sum, volume) => sum + volume, 0) / volumes.length;
}

function candlesFrom(result: Record<string, unknown>): Candle[] {
  const times = result.timestamp;
  const indicators = isRecord(result.indicators) ? result.indicators : null;
  const quote = indicators && Array.isArray(indicators.quote) ? indicators.quote[0] : null;
  if (!Array.isArray(times) || !isRecord(quote)) return [];
  const candles: Candle[] = [];
  const length = times.length;
  for (let index = 0; index < length; index += 1) {
    const time = times[index];
    const open = Array.isArray(quote.open) ? quote.open[index] : null;
    const high = Array.isArray(quote.high) ? quote.high[index] : null;
    const low = Array.isArray(quote.low) ? quote.low[index] : null;
    const close = Array.isArray(quote.close) ? quote.close[index] : null;
    const volume = Array.isArray(quote.volume) ? quote.volume[index] : null;
    if (
      typeof time !== "number" ||
      typeof open !== "number" ||
      typeof high !== "number" ||
      typeof low !== "number" ||
      typeof close !== "number"
    ) {
      continue;
    }
    candles.push({
      time,
      open,
      high,
      low,
      close,
      volume: typeof volume === "number" ? volume : null,
    });
  }
  return candles;
}

export async function getQuotes(symbols: readonly string[]): Promise<QuoteResponse> {
  const key = `quotes:${symbols.join(",")}`;
  const cached = readCache<QuoteResponse>(key, 20_000);
  if (cached) return cached;

  const bySymbol = new Map<string, Quote>();
  try {
    for (const quote of await fetchSpark(symbols)) bySymbol.set(quote.symbol, quote);
  } catch {
    bySymbol.clear();
  }

  const quotes = symbols.map((symbol) => bySymbol.get(symbol) ?? sampleQuote(symbol));
  const response: QuoteResponse = {
    quotes,
    source: sourceOf(quotes.filter((quote) => quote.sample).length, quotes.length),
  };
  if (response.source === "yahoo") writeCache(key, response);
  return response;
}

export async function getChart(symbol: string, range: RangeKey): Promise<ChartSeries> {
  const key = `chart:${symbol}:${range}`;
  const cached = readCache<ChartSeries>(key, range === "1d" ? 30_000 : 120_000);
  if (cached) return cached;
  const query = RANGE_QUERY[range];
  try {
    const url = new URL(`https://query1.finance.yahoo.com/v8/finance/chart/${encodeURIComponent(symbol)}`);
    url.searchParams.set("range", query.range);
    url.searchParams.set("interval", query.interval);
    url.searchParams.set("includePrePost", "false");
    const payload = await yahooJson(url);
    if (!isRecord(payload) || !isRecord(payload.chart) || !Array.isArray(payload.chart.result)) {
      throw new Error("shape");
    }
    const result = payload.chart.result[0];
    if (!isRecord(result) || !isRecord(result.meta)) throw new Error("shape");
    const indicators = isRecord(result.indicators) ? result.indicators : null;
    const quote = indicators && Array.isArray(indicators.quote) ? indicators.quote[0] : null;
    const closes = isRecord(quote) ? quote.close : [];
    const points = downsample(closePoints(result.timestamp, closes), 420);
    const candles = downsample(candlesFrom(result), 320);
    const meta = result.meta;
    const fundamentals = await readFundamentals(symbol);
    const series: ChartSeries = {
      symbol,
      range,
      currency: typeof meta.currency === "string" ? meta.currency : "USD",
      instrument: mapInstrument(meta.instrumentType),
      previousClose: num(meta.previousClose) ?? num(meta.chartPreviousClose),
      open: fundamentals.open ?? sessionOpen(candles, range),
      averageVolume: fundamentals.averageVolume ?? meanVolume(candles, range),
      marketCap: fundamentals.marketCap,
      pe: fundamentals.pe,
      eps: fundamentals.eps,
      beta: fundamentals.beta,
      dividendYield: fundamentals.dividendYield,
      points,
      candles,
      sample: false,
    };
    writeCache(key, series);
    return series;
  } catch {
    return sampleChart(symbol, range);
  }
}

function mapKind(value: unknown): SearchKind | null {
  if (value === "EQUITY" || value === "INDEX" || value === "ETF") return value;
  return null;
}

export async function searchSymbols(query: string): Promise<SearchResponse> {
  const key = `search:${query.toLowerCase()}`;
  const cached = readCache<SearchResponse>(key, 5 * 60_000);
  if (cached) return cached;
  const url = new URL("https://query2.finance.yahoo.com/v1/finance/search");
  url.searchParams.set("q", query);
  url.searchParams.set("quotesCount", "8");
  url.searchParams.set("newsCount", "0");
  const payload = await yahooJson(url);
  const results: SearchHit[] = [];
  const quotes = isRecord(payload) && Array.isArray(payload.quotes) ? payload.quotes : [];
  for (const item of quotes) {
    if (!isRecord(item) || typeof item.symbol !== "string") continue;
    const kind = mapKind(item.quoteType);
    if (!kind) continue;
    const symbol = item.symbol.toUpperCase();
    if (!/^[A-Z0-9.^=-]{1,15}$/.test(symbol)) continue;
    const name =
      (typeof item.shortname === "string" && item.shortname) ||
      (typeof item.longname === "string" && item.longname) ||
      symbol;
    const exchange = typeof item.exchDisp === "string" ? item.exchDisp : "";
    results.push({ symbol, name, exchange, kind });
    if (results.length >= 8) break;
  }
  const response = { results };
  writeCache(key, response);
  return response;
}
