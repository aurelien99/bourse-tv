import { isRangeKey } from "@/lib/ranges";
import { allowRequest } from "@/lib/rate-limit";
import { isSymbol } from "@/lib/symbols";
import { getChart } from "@/lib/yahoo";

export async function GET(request: Request) {
  if (!allowRequest("chart", 120)) {
    return Response.json({ error: "Trop de demandes. Réessayez dans un instant." }, { status: 429 });
  }
  const url = new URL(request.url);
  const symbol = (url.searchParams.get("symbol") ?? "").trim().toUpperCase();
  const range = url.searchParams.get("range") ?? "";
  if (!isSymbol(symbol) || !isRangeKey(range)) {
    return Response.json({ error: "Symbole ou période invalide." }, { status: 400 });
  }
  const series = await getChart(symbol, range);
  return Response.json(series, { headers: { "Cache-Control": "no-store" } });
}
