export type PlotPoint = { x: number; y: number };

export function domain(values: number[], extra?: number | null): { min: number; max: number } {
  let min = Math.min(...values);
  let max = Math.max(...values);
  if (extra != null && Number.isFinite(extra)) {
    min = Math.min(min, extra);
    max = Math.max(max, extra);
  }
  if (!Number.isFinite(min) || !Number.isFinite(max)) return { min: 0, max: 1 };
  if (min === max) {
    const pad = Math.abs(min) * 0.004 || 1;
    return { min: min - pad, max: max + pad };
  }
  return { min, max };
}

export function seriesPoints(values: number[], min: number, max: number): PlotPoint[] {
  const span = max - min || 1;
  return values.map((value, index) => {
    const x = values.length === 1 ? 50 : (index / (values.length - 1)) * 100;
    const y = 8 + (1 - (value - min) / span) * 84;
    return { x, y };
  });
}

export function toSmoothPath(points: PlotPoint[]): string {
  const first = points[0];
  if (!first) return "";
  if (points.length === 1) return `M${first.x.toFixed(2)} ${first.y.toFixed(2)}`;
  let path = `M${first.x.toFixed(2)} ${first.y.toFixed(2)}`;
  for (let index = 0; index < points.length - 1; index += 1) {
    const p0 = points[Math.max(0, index - 1)] ?? first;
    const p1 = points[index] ?? first;
    const p2 = points[index + 1] ?? p1;
    const p3 = points[Math.min(points.length - 1, index + 2)] ?? p2;
    const c1x = p1.x + (p2.x - p0.x) / 6;
    const c1y = p1.y + (p2.y - p0.y) / 6;
    const c2x = p2.x - (p3.x - p1.x) / 6;
    const c2y = p2.y - (p3.y - p1.y) / 6;
    path += ` C${c1x.toFixed(2)} ${c1y.toFixed(2)}, ${c2x.toFixed(2)} ${c2y.toFixed(2)}, ${p2.x.toFixed(2)} ${p2.y.toFixed(2)}`;
  }
  return path;
}

export function downsample<T>(items: T[], max: number): T[] {
  if (items.length <= max) return items;
  const out: T[] = [];
  const step = (items.length - 1) / (max - 1);
  for (let index = 0; index < max; index += 1) {
    const item = items[Math.round(index * step)];
    if (item !== undefined) out.push(item);
  }
  return out;
}
