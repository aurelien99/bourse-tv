import { cacheLife } from "next/cache";
import { DEFAULT_SYMBOLS } from "@/lib/symbols";
import type { QuoteResponse } from "@/lib/types";
import { getQuotes } from "@/lib/yahoo";

export async function getInitialQuotes(): Promise<QuoteResponse> {
  "use cache";
  cacheLife("minutes");
  return getQuotes(DEFAULT_SYMBOLS);
}
