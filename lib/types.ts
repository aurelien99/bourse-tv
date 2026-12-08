export type Instrument = "EQUITY" | "INDEX" | "ETF" | "OTHER";

export type Quote = {
  symbol: string;
  name: string;
  exchange: string;
  currency: string;
  instrument: Instrument;
  price: number;
  previousClose: number;
  change: number;
  changePercent: number;
  dayHigh: number | null;
  dayLow: number | null;
  volume: number | null;
  fiftyTwoWeekHigh: number | null;
  fiftyTwoWeekLow: number | null;
  decimals: number;
  sparkline: number[];
  sparkTimes: number[];
  marketTime: number | null;
  sample: boolean;
};

export type Candle = {
  time: number;
  open: number;
  high: number;
  low: number;
  close: number;
  volume: number | null;
};

export type RangeKey =
  | "1d"
  | "5d"
  | "1mo"
  | "3mo"
  | "6mo"
  | "ytd"
  | "1y"
  | "2y"
  | "5y"
  | "10y"
  | "max";

export type ChartSeries = {
  symbol: string;
  range: RangeKey;
  currency: string;
  instrument: Instrument;
  previousClose: number | null;
  open: number | null;
  averageVolume: number | null;
  marketCap: number | null;
  pe: number | null;
  eps: number | null;
  beta: number | null;
  dividendYield: number | null;
  points: { time: number; close: number }[];
  candles: Candle[];
  sample: boolean;
};

export type QuoteSource = "yahoo" | "sample" | "mixed";

export type QuoteResponse = {
  quotes: Quote[];
  source: QuoteSource;
};

export type SearchKind = "EQUITY" | "INDEX" | "ETF";

export type SearchHit = {
  symbol: string;
  name: string;
  exchange: string;
  kind: SearchKind;
};

export type SearchResponse = {
  results: SearchHit[];
};

export const SCREENSAVER_MODES = [
  "horizon",
  "projector",
  "slideshow",
  "mosaic",
  "ribbon",
  "candles",
  "orbit",
  "shuffle",
] as const;

export type ScreensaverMode = (typeof SCREENSAVER_MODES)[number];

export const CONCRETE_MODES = [
  "horizon",
  "projector",
  "slideshow",
  "mosaic",
  "ribbon",
  "candles",
  "orbit",
] as const;

export type ConcreteMode = (typeof CONCRETE_MODES)[number];
