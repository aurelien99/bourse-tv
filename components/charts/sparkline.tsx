import { domain, seriesPoints, toSmoothPath } from "@/lib/geometry";
import { cn } from "@/lib/utils";

export function Sparkline({
  values,
  positive,
  className,
}: {
  values: number[];
  positive: boolean;
  className?: string;
}) {
  if (values.length < 2) {
    return <span className={cn("block h-9 w-16 sm:w-28", className)} />;
  }
  const { min, max } = domain(values);
  const path = toSmoothPath(seriesPoints(values, min, max));
  return (
    <svg viewBox="0 0 100 100" preserveAspectRatio="none" className={cn("h-9 w-16 sm:w-28", className)} aria-hidden>
      <path
        d={path}
        fill="none"
        stroke={positive ? "#30d158" : "#ff453a"}
        strokeWidth="3"
        strokeLinecap="round"
        strokeLinejoin="round"
        vectorEffect="non-scaling-stroke"
      />
    </svg>
  );
}
