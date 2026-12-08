export const DEFAULT_SYMBOLS = [
  "^FCHI",
  "^GSPC",
  "MC.PA",
  "OR.PA",
  "AIR.PA",
  "TTE.PA",
  "RMS.PA",
  "ASML.AS",
  "AAPL",
  "NVDA",
  "MSFT",
  "AMZN",
] as const;

export const MAX_SYMBOLS = 24;

const SYMBOL_PATTERN = /^[A-Z0-9.^=-]{1,15}$/;

export function isSymbol(value: string): boolean {
  return SYMBOL_PATTERN.test(value);
}

export function parseSymbols(raw: string | null): string[] {
  if (!raw) return [];
  const unique: string[] = [];
  for (const part of raw.split(",")) {
    const symbol = part.trim().toUpperCase();
    if (!isSymbol(symbol) || unique.includes(symbol)) continue;
    unique.push(symbol);
    if (unique.length >= MAX_SYMBOLS) break;
  }
  return unique;
}

export function parseSearchQuery(raw: string | null): string | null {
  if (!raw) return null;
  const query = raw.trim();
  if (query.length < 1 || query.length > 40) return null;
  if (/[\u0000-\u001f]/.test(query)) return null;
  return query;
}

const FAVORITES_KEY = "bourse-tv-favorites";
const MODE_KEY = "bourse-tv-mode";

export function readStoredFavorites(): string[] | null {
  try {
    const raw = localStorage.getItem(FAVORITES_KEY);
    if (!raw) return null;
    const parsed: unknown = JSON.parse(raw);
    if (!Array.isArray(parsed)) return null;
    const symbols = parseSymbols(
      parsed.filter((item): item is string => typeof item === "string").join(","),
    );
    return symbols.length > 0 ? symbols : null;
  } catch {
    return null;
  }
}

export function writeStoredFavorites(symbols: readonly string[]): void {
  localStorage.setItem(FAVORITES_KEY, JSON.stringify(symbols));
}

export function readStoredMode(): string | null {
  try {
    return localStorage.getItem(MODE_KEY);
  } catch {
    return null;
  }
}

export function writeStoredMode(mode: string): void {
  localStorage.setItem(MODE_KEY, mode);
}
