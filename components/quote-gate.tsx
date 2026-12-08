import { Shell } from "@/components/shell";
import { getInitialQuotes } from "@/lib/initial-quotes";
import { DEFAULT_SYMBOLS } from "@/lib/symbols";

export async function QuoteGate() {
  const initial = await getInitialQuotes();
  return <Shell initial={initial} defaultSymbols={[...DEFAULT_SYMBOLS]} />;
}
