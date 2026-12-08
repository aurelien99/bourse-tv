"use client";

import { useId, useState } from "react";
import { formatAxisTime, formatPlain, formatScrubTime } from "@/lib/format";
import { domain, toSmoothPath, type PlotPoint } from "@/lib/geometry";
import type { AxisMode } from "@/lib/ranges";
import { cn } from "@/lib/utils";

export type MarketPoint = { time: number; close: number; volume: number | null };

const SCRUB = "#64d2ff";

export function MarketChart({
  points,
  positive,
  baseline,
  axis,
  scrubIndex,
  className,
}: {
  points: MarketPoint[];
  positive: boolean;
  baseline?: number | null;
  axis: AxisMode;
  scrubIndex?: number | null;
  className?: string;
}) {
  const rawId = useId();
  const gradientId = `market-${rawId.replace(/:/g, "")}`;
  const [hover, setHover] = useState<number | null>(null);
  if (points.length < 2) return <div className={cn("h-full w-full", className)} />;

  const closes = points.map((point) => point.close);
  const { min, max } = domain(closes, baseline);
  const maxVolume = Math.max(...points.map((point) => point.volume ?? 0));
  const hasVolume = maxVolume > 0;
  const plotTop = 8;
  const plotBottom = hasVolume ? 72 : 94;
  const volumeTop = 78;
  const volumeBottom = 98;
  const span = max - min || 1;
  const plotted: PlotPoint[] = points.map((point, index) => ({
    x: (index / (points.length - 1)) * 100,
    y: plotTop + (1 - (point.close - min) / span) * (plotBottom - plotTop),
  }));
  const line = toSmoothPath(plotted);
  const first = plotted[0];
  const last = plotted[plotted.length - 1];
  if (!first || !last) return <div className={cn("h-full w-full", className)} />;
  const area = `${line} L${last.x.toFixed(2)} ${plotBottom} L${first.x.toFixed(2)} ${plotBottom} Z`;
  const active = hover ?? (scrubIndex == null ? null : Math.min(points.length - 1, Math.max(0, scrubIndex)));
  const color = active == null ? (positive ? "#30d158" : "#ff453a") : SCRUB;
  const baseY = baseline == null ? null : plotTop + (1 - (baseline - min) / span) * (plotBottom - plotTop);
  const ticks = [max, max - span / 3, max - (span * 2) / 3, min];
  const labels = [0, 0.33, 0.66, 1].map((ratio) => points[Math.round(ratio * (points.length - 1))]?.time ?? 0);
  const mark = active == null ? null : plotted[active];
  const marked = active == null ? null : points[active];
  const barWidth = Math.max(0.35, (100 / points.length) * 0.62);

  return (
    <div className={cn("flex h-full min-h-0 flex-col", className)}>
      <div className="relative min-h-0 flex-1">
        <div className="absolute inset-0 pr-14">
          <svg
            viewBox="0 0 100 100"
            preserveAspectRatio="none"
            className="h-full w-full touch-none"
            role="img"
            aria-label="Graphique du cours"
            onPointerMove={(event) => {
              const rect = event.currentTarget.getBoundingClientRect();
              const ratio = rect.width <= 0 ? 0 : (event.clientX - rect.left) / rect.width;
              setHover(Math.min(points.length - 1, Math.max(0, Math.round(ratio * (points.length - 1)))));
            }}
            onPointerLeave={() => setHover(null)}
          >
            <defs>
              <linearGradient id={gradientId} x1="0" y1="0" x2="0" y2="1">
                <stop offset="0%" stopColor={color} stopOpacity="0.34" />
                <stop offset="78%" stopColor={color} stopOpacity="0.05" />
                <stop offset="100%" stopColor={color} stopOpacity="0" />
              </linearGradient>
            </defs>
            {ticks.map((tick, index) => {
              const y = plotTop + (1 - (tick - min) / span) * (plotBottom - plotTop);
              return (
                <line
                  key={index}
                  x1="0"
                  x2="100"
                  y1={y}
                  y2={y}
                  stroke="rgba(255,255,255,0.14)"
                  strokeWidth="1"
                  vectorEffect="non-scaling-stroke"
                />
              );
            })}
            {baseY != null ? (
              <line
                x1="0"
                x2="100"
                y1={baseY}
                y2={baseY}
                stroke="rgba(255,255,255,0.4)"
                strokeDasharray="1.2 1.4"
                strokeWidth="1"
                vectorEffect="non-scaling-stroke"
              />
            ) : null}
            <path d={area} fill={`url(#${gradientId})`} />
            <path
              d={line}
              fill="none"
              stroke={color}
              strokeWidth="2.25"
              strokeLinejoin="round"
              strokeLinecap="round"
              vectorEffect="non-scaling-stroke"
            />
            {hasVolume
              ? points.map((point, index) => {
                  const volume = point.volume ?? 0;
                  if (volume <= 0) return null;
                  const height = (volume / maxVolume) * (volumeBottom - volumeTop);
                  const x = plotted[index]?.x ?? 0;
                  return (
                    <rect
                      key={index}
                      x={x - barWidth / 2}
                      y={volumeBottom - height}
                      width={barWidth}
                      height={height}
                      fill={color}
                      opacity="0.45"
                    />
                  );
                })
              : null}
            {mark ? (
              <line
                x1={mark.x}
                x2={mark.x}
                y1={plotTop}
                y2={hasVolume ? volumeBottom : plotBottom}
                stroke={SCRUB}
                strokeWidth="1.25"
                vectorEffect="non-scaling-stroke"
              />
            ) : null}
          </svg>
          {mark ? (
            <span
              className="pointer-events-none absolute size-2.5 -translate-x-1/2 -translate-y-1/2 rounded-full bg-[#64d2ff]"
              style={{ left: `${mark.x}%`, top: `${mark.y}%` }}
            />
          ) : null}
          {mark && marked ? (
            <span
              className="pointer-events-none absolute -translate-x-1/2 text-xs font-medium whitespace-nowrap text-[#64d2ff] tabular-nums"
              style={{ left: `${Math.min(86, Math.max(14, mark.x))}%`, top: "0.2rem" }}
            >
              {formatScrubTime(marked.time, axis)}
              <span className="ml-2">{formatPlain(marked.close)}</span>
            </span>
          ) : null}
        </div>
        <div
          className="pointer-events-none absolute top-0 right-0 flex w-14 flex-col justify-between py-1 text-right text-[11px] text-white/45 tabular-nums"
          style={{ height: hasVolume ? "74%" : "100%" }}
        >
          {ticks.map((tick, index) => (
            <span key={index}>{formatPlain(tick)}</span>
          ))}
        </div>
      </div>
      <div className="flex h-5 items-end justify-between pr-14 text-[11px] text-white/40 tabular-nums">
        {labels.map((time, index) => (
          <span key={index}>{formatAxisTime(time, axis)}</span>
        ))}
      </div>
    </div>
  );
}
