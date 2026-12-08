"use client";

import { useId } from "react";
import { domain, seriesPoints, toSmoothPath } from "@/lib/geometry";
import { cn } from "@/lib/utils";

export function AreaChart({
  values,
  baseline,
  positive,
  className,
  marker = false,
}: {
  values: number[];
  baseline?: number | null;
  positive: boolean;
  className?: string;
  marker?: boolean;
}) {
  const rawId = useId();
  const gradientId = `area-${rawId.replace(/:/g, "")}`;
  if (values.length < 2) {
    return <div className={cn("h-full w-full", className)} />;
  }
  const { min, max } = domain(values, baseline);
  const points = seriesPoints(values, min, max);
  const line = toSmoothPath(points);
  const first = points[0];
  const last = points[points.length - 1];
  if (!first || !last) return <div className={cn("h-full w-full", className)} />;
  const area = `${line} L${last.x.toFixed(2)} 100 L${first.x.toFixed(2)} 100 Z`;
  const color = positive ? "#30d158" : "#ff453a";
  const basePoint = baseline == null ? null : seriesPoints([baseline], min, max)[0];

  return (
    <div className={cn("relative h-full w-full", className)}>
      <svg
        viewBox="0 0 100 100"
        preserveAspectRatio="none"
        className="absolute inset-0 h-full w-full"
        aria-hidden
      >
        <defs>
          <linearGradient id={gradientId} x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stopColor={color} stopOpacity="0.38" />
            <stop offset="70%" stopColor={color} stopOpacity="0.05" />
            <stop offset="100%" stopColor={color} stopOpacity="0" />
          </linearGradient>
        </defs>
        {basePoint ? (
          <line
            x1="0"
            x2="100"
            y1={basePoint.y}
            y2={basePoint.y}
            stroke="rgba(255,255,255,0.38)"
            strokeDasharray="1.4 1.5"
            strokeWidth="1"
            vectorEffect="non-scaling-stroke"
          />
        ) : null}
        <path d={area} fill={`url(#${gradientId})`} />
        <path
          d={line}
          fill="none"
          stroke={color}
          strokeWidth="2.5"
          strokeLinecap="round"
          strokeLinejoin="round"
          vectorEffect="non-scaling-stroke"
        />
      </svg>
      {marker ? (
        <span
          className="absolute size-2.5 -translate-x-1/2 -translate-y-1/2 rounded-full"
          style={{ left: `${last.x}%`, top: `${last.y}%`, background: color }}
        />
      ) : null}
    </div>
  );
}
