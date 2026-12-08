"use client";

import { useEffect, useRef, useState } from "react";
import type { Candle } from "@/lib/types";
import { cn } from "@/lib/utils";

export function CandleChart({ candles, className }: { candles: Candle[]; className?: string }) {
  const ref = useRef<HTMLDivElement>(null);
  const [box, setBox] = useState({ width: 960, height: 480 });

  useEffect(() => {
    const element = ref.current;
    if (!element) return;
    const observer = new ResizeObserver(() => {
      const rect = element.getBoundingClientRect();
      if (rect.width > 0 && rect.height > 0) {
        setBox({ width: rect.width, height: rect.height });
      }
    });
    observer.observe(element);
    return () => observer.disconnect();
  }, []);

  const visible = candles.slice(-56);
  const width = box.width;
  const height = box.height;
  const pad = 12;
  const min = visible.length ? Math.min(...visible.map((candle) => candle.low)) : 0;
  const max = visible.length ? Math.max(...visible.map((candle) => candle.high)) : 1;
  const span = max - min || 1;
  const slot = visible.length ? width / visible.length : width;
  const y = (value: number) => pad + (1 - (value - min) / span) * (height - pad * 2);

  return (
    <div ref={ref} className={cn("h-full w-full", className)}>
      {visible.length >= 2 ? (
        <svg viewBox={`0 0 ${width} ${height}`} className="h-full w-full" aria-hidden>
          {visible.map((candle, index) => {
            const up = candle.close >= candle.open;
            const color = up ? "#30d158" : "#ff453a";
            const center = index * slot + slot / 2;
            const bodyWidth = Math.max(3, slot * 0.56);
            const top = y(Math.max(candle.open, candle.close));
            const bodyHeight = Math.max(1.5, Math.abs(y(candle.open) - y(candle.close)));
            return (
              <g key={candle.time}>
                <line
                  x1={center}
                  x2={center}
                  y1={y(candle.high)}
                  y2={y(candle.low)}
                  stroke={color}
                  strokeWidth="1.25"
                />
                <rect x={center - bodyWidth / 2} y={top} width={bodyWidth} height={bodyHeight} fill={color} rx="1" />
              </g>
            );
          })}
        </svg>
      ) : null}
    </div>
  );
}
