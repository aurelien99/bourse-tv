import { Suspense } from "react";
import { BootScreen } from "@/components/boot-screen";
import { QuoteGate } from "@/components/quote-gate";

export default function Page() {
  return (
    <Suspense fallback={<BootScreen />}>
      <QuoteGate />
    </Suspense>
  );
}
