"use client";

import { useEffect, useMemo, useRef, useState } from "react";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { instrumentLabel } from "@/lib/format";
import { MAX_SYMBOLS } from "@/lib/symbols";
import type { SearchHit, SearchResponse } from "@/lib/types";
import { cn } from "@/lib/utils";

export function SearchDialog({
  open,
  count,
  onOpenChange,
  onPick,
}: {
  open: boolean;
  count: number;
  onOpenChange: (open: boolean) => void;
  onPick: (symbol: string) => void;
}) {
  const inputRef = useRef<HTMLInputElement>(null);
  const [query, setQuery] = useState("");
  const [payload, setPayload] = useState<{ query: string; results: SearchHit[]; status: "ready" | "error" } | null>(
    null,
  );
  const [hi, setHi] = useState(0);
  const full = count >= MAX_SYMBOLS;
  const trimmed = query.trim();
  const results = useMemo(
    () => (payload?.query === trimmed ? payload.results : []),
    [payload, trimmed],
  );
  const status = trimmed.length === 0 ? "idle" : payload?.query === trimmed ? payload.status : "loading";
  const safeHi = results.length === 0 ? 0 : Math.min(hi, results.length - 1);

  useEffect(() => {
    if (!open) return;
    const timer = window.setTimeout(() => inputRef.current?.focus(), 40);
    return () => window.clearTimeout(timer);
  }, [open]);

  useEffect(() => {
    if (!open || trimmed.length < 1) return;
    const controller = new AbortController();
    const timer = window.setTimeout(() => {
      fetch(`/api/search?q=${encodeURIComponent(trimmed)}`, {
        cache: "no-store",
        signal: controller.signal,
      })
        .then(async (response) => {
          if (!response.ok) throw new Error("search");
          const body: unknown = await response.json();
          if (!isSearch(body)) throw new Error("shape");
          setPayload({ query: trimmed, results: body.results, status: "ready" });
          setHi(0);
        })
        .catch((error: unknown) => {
          if (error instanceof DOMException && error.name === "AbortError") return;
          setPayload({ query: trimmed, results: [], status: "error" });
        });
    }, 220);
    return () => {
      controller.abort();
      window.clearTimeout(timer);
    };
  }, [open, trimmed]);

  useEffect(() => {
    if (!open) return;
    function onKey(event: KeyboardEvent) {
      if (event.key === "ArrowDown") {
        event.preventDefault();
        setHi((index) => Math.min(Math.max(results.length - 1, 0), index + 1));
      } else if (event.key === "ArrowUp") {
        event.preventDefault();
        setHi((index) => Math.max(0, index - 1));
      } else if (event.key === "Enter") {
        const hit = results[safeHi];
        if (!hit || full) return;
        event.preventDefault();
        onPick(hit.symbol);
      }
    }
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [full, onPick, open, results, safeHi]);

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent
        className="w-[min(880px,calc(100%-2rem))] max-w-none p-6 sm:max-w-none sm:p-8"
        data-testid="search-dialog"
      >
        <DialogHeader>
          <DialogTitle className="text-2xl">Ajouter une valeur</DialogTitle>
          <DialogDescription className="text-base">
            {full
              ? `La liste contient déjà ${MAX_SYMBOLS} valeurs.`
              : "Un nom, un symbole ou un indice. Les favoris restent sur cet écran."}
          </DialogDescription>
        </DialogHeader>
        <Input
          ref={inputRef}
          value={query}
          disabled={full}
          placeholder="LVMH, CAC 40, AAPL…"
          className="h-14 rounded-2xl px-4 text-xl md:text-xl"
          onChange={(event) => setQuery(event.target.value)}
          aria-label="Rechercher une valeur"
        />
        <div className="max-h-[46vh] overflow-y-auto">
          {status === "loading" ? <p className="px-2 py-4 text-white/55">Recherche…</p> : null}
          {status === "error" ? <p className="px-2 py-4 text-white/55">La recherche est indisponible.</p> : null}
          {status === "ready" && results.length === 0 ? (
            <p className="px-2 py-4 text-white/55">Aucun titre pour « {query.trim()} ».</p>
          ) : null}
          <ul className="flex flex-col gap-1">
            {results.map((hit, index) => (
              <li key={hit.symbol}>
                <button
                  type="button"
                  disabled={full}
                  className={cn(
                    "flex w-full items-center justify-between gap-4 rounded-2xl px-4 py-3 text-left",
                    index === safeHi && "bg-white/10 ring-1 ring-white/40",
                  )}
                  onMouseEnter={() => setHi(index)}
                  onClick={() => onPick(hit.symbol)}
                >
                  <span className="min-w-0">
                    <span className="block text-lg font-medium">{hit.name}</span>
                    <span className="text-sm text-white/50">
                      {instrumentLabel(hit.kind)}
                      {hit.exchange ? ` · ${hit.exchange}` : ""}
                    </span>
                  </span>
                  <span className="shrink-0 tabular-nums text-white/70">{hit.symbol}</span>
                </button>
              </li>
            ))}
          </ul>
        </div>
      </DialogContent>
    </Dialog>
  );
}

function isSearch(value: unknown): value is SearchResponse {
  if (typeof value !== "object" || value === null) return false;
  return Array.isArray((value as SearchResponse).results);
}
