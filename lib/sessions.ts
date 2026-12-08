export type Venue = "paris" | "newyork" | "other";

const NEW_YORK_INDEXES = new Set(["^GSPC", "^DJI", "^IXIC", "^RUT", "^VIX", "^NDX"]);

export function venueFor(symbol: string): Venue {
  if (symbol.endsWith(".PA") || symbol.endsWith(".AS") || symbol.endsWith(".DE") || symbol === "^FCHI") {
    return "paris";
  }
  if (NEW_YORK_INDEXES.has(symbol) || (!symbol.includes(".") && !symbol.startsWith("^"))) {
    return "newyork";
  }
  return "other";
}

type Zoned = { weekday: string; minutes: number };

function zoned(date: Date, timeZone: string): Zoned {
  const parts = new Intl.DateTimeFormat("en-GB", {
    timeZone,
    weekday: "short",
    hour: "2-digit",
    minute: "2-digit",
    hourCycle: "h23",
  }).formatToParts(date);
  const bag = Object.fromEntries(parts.map((part) => [part.type, part.value]));
  return {
    weekday: bag.weekday ?? "Mon",
    minutes: Number(bag.hour ?? "0") * 60 + Number(bag.minute ?? "0"),
  };
}

function within(date: Date, timeZone: string, open: number, close: number): boolean {
  const clock = zoned(date, timeZone);
  if (clock.weekday === "Sat" || clock.weekday === "Sun") return false;
  return clock.minutes >= open && clock.minutes < close;
}

export function venueOpen(venue: Venue, now: Date): boolean {
  switch (venue) {
    case "paris":
      return within(now, "Europe/Paris", 9 * 60, 17 * 60 + 30);
    case "newyork":
      return within(now, "America/New_York", 9 * 60 + 30, 16 * 60);
    case "other":
      return false;
    default: {
      const unreachable: never = venue;
      return unreachable;
    }
  }
}

export function sessionLabel(symbol: string, now: Date): string {
  const venue = venueFor(symbol);
  if (venue === "other") return "Dernier cours";
  return venueOpen(venue, now) ? "Ouvert" : "Clôture";
}

export function marketSummary(symbols: readonly string[], now: Date): string {
  const venues = new Set(symbols.map(venueFor));
  const open: string[] = [];
  if (venues.has("paris") && venueOpen("paris", now)) open.push("Paris ouvert");
  if (venues.has("newyork") && venueOpen("newyork", now)) open.push("New York ouvert");
  if (open.length === 0) return "Marché boursier fermé";
  return open.join(" · ");
}
