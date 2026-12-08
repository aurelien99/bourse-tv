const buckets = new Map<string, number[]>();

export function allowRequest(bucket: string, limit: number): boolean {
  const now = Date.now();
  const recent = (buckets.get(bucket) ?? []).filter((stamp) => now - stamp < 60_000);
  if (recent.length >= limit) {
    buckets.set(bucket, recent);
    return false;
  }
  recent.push(now);
  buckets.set(bucket, recent);
  return true;
}
