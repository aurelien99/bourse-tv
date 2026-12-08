import { formatPercent, toneOf } from "@/lib/format";
import { cn } from "@/lib/utils";

export function PercentPill({ value, className }: { value: number; className?: string }) {
  const tone = toneOf(value);
  return (
    <span
      className={cn(
        "inline-flex items-center justify-center rounded-md px-2 py-0.5 text-sm font-semibold tabular-nums text-white",
        tone === "up" && "bg-[#30d158]",
        tone === "down" && "bg-[#ff453a]",
        tone === "flat" && "bg-white/25",
        className,
      )}
    >
      {formatPercent(value)}
    </span>
  );
}
