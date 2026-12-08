import { allowRequest } from "@/lib/rate-limit";
import { parseSymbols } from "@/lib/symbols";
import { getQuotes } from "@/lib/yahoo";

export async function GET(request: Request) {
  if (!allowRequest("quotes", 90)) {
    return Response.json({ error: "Trop de demandes. Réessayez dans un instant." }, { status: 429 });
  }
  const symbols = parseSymbols(new URL(request.url).searchParams.get("symbols"));
  if (symbols.length === 0) {
    return Response.json({ error: "Indiquez au moins un symbole." }, { status: 400 });
  }
  const body = await getQuotes(symbols);
  return Response.json(body, { headers: { "Cache-Control": "no-store" } });
}
