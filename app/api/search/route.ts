import { allowRequest } from "@/lib/rate-limit";
import { parseSearchQuery } from "@/lib/symbols";
import { searchSymbols } from "@/lib/yahoo";

export async function GET(request: Request) {
  if (!allowRequest("search", 40)) {
    return Response.json({ error: "Trop de recherches. Réessayez dans un instant." }, { status: 429 });
  }
  const query = parseSearchQuery(new URL(request.url).searchParams.get("q"));
  if (!query) {
    return Response.json({ error: "Saisissez un nom ou un symbole." }, { status: 400 });
  }
  try {
    const body = await searchSymbols(query);
    return Response.json(body, { headers: { "Cache-Control": "no-store" } });
  } catch {
    return Response.json({ error: "La recherche est indisponible." }, { status: 502 });
  }
}
