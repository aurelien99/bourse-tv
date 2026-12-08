"use client";

import { useState } from "react";
import { useNow } from "@/components/clock";
import { DetailScreen } from "@/components/detail-screen";
import { HomeScreen } from "@/components/home-screen";
import { useQuotes } from "@/components/market-data";
import { ModeGallery } from "@/components/mode-gallery";
import { useFavoriteSymbols, useStoredMode, writeStoredFavorites, writeStoredMode } from "@/lib/preferences";
import { useRemote, type RemoteKey } from "@/components/remote";
import { ScreensaverFrame } from "@/components/screensaver/frame";
import { SearchDialog } from "@/components/search-dialog";
import { RANGE_KEYS } from "@/lib/ranges";
import { MAX_SYMBOLS } from "@/lib/symbols";
import type { QuoteResponse, RangeKey, ScreensaverMode } from "@/lib/types";
import { SCREENSAVER_MODES } from "@/lib/types";

type View = "home" | "detail" | "gallery" | "sleep";
type HomeZone = "add" | "sleep" | "list";
type DetailZone = "back" | "chart" | "range" | "sleep" | "remove";

export function Shell({ initial, defaultSymbols }: { initial: QuoteResponse; defaultSymbols: string[] }) {
  const symbols = useFavoriteSymbols(defaultSymbols);
  const mode = useStoredMode();
  const [view, setView] = useState<View>("home");
  const [returnView, setReturnView] = useState<"home" | "detail">("home");
  const [homeZone, setHomeZone] = useState<HomeZone>("list");
  const [detailZone, setDetailZone] = useState<DetailZone>("chart");
  const [focusIndex, setFocusIndex] = useState(0);
  const [rangeIndex, setRangeIndex] = useState(0);
  const [galleryIndex, setGalleryIndex] = useState(SCREENSAVER_MODES.indexOf("shuffle"));
  const [searchOpen, setSearchOpen] = useState(false);
  const [searchEpoch, setSearchEpoch] = useState(0);
  const now = useNow();
  const safeIndex = symbols.length === 0 ? 0 : Math.min(focusIndex, symbols.length - 1);
  const { quotes, source, status, retry } = useQuotes(symbols, initial);

  const range = RANGE_KEYS[rangeIndex] ?? "1d";
  const activeSymbol = symbols[safeIndex] ?? null;
  const activeQuote = quotes.find((quote) => quote.symbol === activeSymbol) ?? null;
  const ordered = symbols.flatMap((symbol) => {
    const quote = quotes.find((item) => item.symbol === symbol);
    return quote ? [quote] : [];
  });
  const sleepIndex = Math.max(
    0,
    ordered.findIndex((quote) => quote.symbol === activeSymbol),
  );

  function openGallery() {
    const index = SCREENSAVER_MODES.indexOf(mode);
    setGalleryIndex(index >= 0 ? index : 0);
    setView("gallery");
  }

  function openSearch() {
    setSearchEpoch((value) => value + 1);
    setSearchOpen(true);
  }

  function launch(next: ScreensaverMode, back: "home" | "detail") {
    writeStoredMode(next);
    setReturnView(back);
    setView("sleep");
  }

  function pickSymbol(symbol: string) {
    if (!symbols.includes(symbol) && symbols.length >= MAX_SYMBOLS) return;
    if (!symbols.includes(symbol)) writeStoredFavorites([...symbols, symbol]);
    const next = symbols.includes(symbol) ? symbols : [...symbols, symbol];
    const index = next.indexOf(symbol);
    setFocusIndex(index >= 0 ? index : 0);
    setHomeZone("list");
    setSearchOpen(false);
    setView("home");
  }

  function removeActive() {
    const symbol = symbols[safeIndex];
    if (!symbol) return;
    writeStoredFavorites(symbols.filter((item) => item !== symbol));
    setFocusIndex((index) => Math.max(0, index - 1));
    setHomeZone("list");
    setView("home");
  }

  function onKey(key: RemoteKey) {
    switch (view) {
      case "sleep":
        onSleepKey(key);
        return;
      case "gallery":
        onGalleryKey(key);
        return;
      case "detail":
        onDetailKey(key);
        return;
      case "home":
        onHomeKey(key);
        return;
      default: {
        const unreachable: never = view;
        return unreachable;
      }
    }
  }

  function onSleepKey(key: RemoteKey) {
    if (key === "Escape") {
      setView(returnView);
      return;
    }
    if (key === "ArrowLeft" || key === "ArrowRight") {
      const order = SCREENSAVER_MODES.filter((item) => item !== "shuffle");
      const current = mode === "shuffle" ? "horizon" : mode;
      const index = order.indexOf(current);
      const step = key === "ArrowRight" ? 1 : -1;
      const next = order[(index + step + order.length) % order.length];
      if (next) writeStoredMode(next);
      return;
    }
    if (symbols.length === 0) return;
    if (key === "ArrowUp") setFocusIndex((index) => (index - 1 + symbols.length) % symbols.length);
    if (key === "ArrowDown") setFocusIndex((index) => (index + 1) % symbols.length);
  }

  function onGalleryKey(key: RemoteKey) {
    if (key === "Escape") {
      setView("home");
      return;
    }
    if (key === "ArrowLeft") {
      setGalleryIndex((index) => (index - 1 + SCREENSAVER_MODES.length) % SCREENSAVER_MODES.length);
    }
    if (key === "ArrowRight") {
      setGalleryIndex((index) => (index + 1) % SCREENSAVER_MODES.length);
    }
    if (key === "Enter") {
      const picked = SCREENSAVER_MODES[galleryIndex];
      if (picked) launch(picked, "home");
    }
  }

  function onDetailKey(key: RemoteKey) {
    if (key === "Escape") {
      setView("home");
      return;
    }
    if (key === "ArrowUp") {
      setDetailZone((zone) =>
        zone === "remove" ? "sleep" : zone === "sleep" ? "range" : zone === "range" ? "chart" : zone === "chart" ? "back" : "back",
      );
      return;
    }
    if (key === "ArrowDown") {
      setDetailZone((zone) =>
        zone === "back" ? "chart" : zone === "chart" ? "range" : zone === "range" ? "sleep" : "remove",
      );
      return;
    }
    if (detailZone === "range" && key === "ArrowLeft") setRangeIndex((index) => Math.max(0, index - 1));
    if (detailZone === "range" && key === "ArrowRight") setRangeIndex((index) => Math.min(RANGE_KEYS.length - 1, index + 1));
    if (key === "Enter" && detailZone === "back") setView("home");
    if (key === "Enter" && detailZone === "sleep") launch("horizon", "detail");
    if (key === "Enter" && detailZone === "remove") removeActive();
  }

  function onHomeKey(key: RemoteKey) {
    if (key === "ArrowUp") {
      if (homeZone !== "list" || focusIndex === 0 || symbols.length === 0) setHomeZone("sleep");
      else setFocusIndex((index) => index - 1);
      return;
    }
    if (key === "ArrowDown") {
      if (homeZone !== "list" || symbols.length === 0) setHomeZone(symbols.length === 0 ? "add" : "list");
      else setFocusIndex((index) => Math.min(symbols.length - 1, index + 1));
      return;
    }
    if (key === "ArrowLeft") setHomeZone("add");
    if (key === "ArrowRight") setHomeZone("sleep");
    if (key === "Enter" && homeZone === "add") openSearch();
    if (key === "Enter" && homeZone === "sleep") openGallery();
    if (key === "Enter" && homeZone === "list" && symbols.length > 0) {
      setDetailZone("chart");
      setView("detail");
    }
  }

  useRemote(!searchOpen, onKey);

  return (
    <main className="h-dvh overflow-hidden bg-black text-white">
      {view === "home" ? (
        <HomeScreen
          symbols={symbols}
          quotes={quotes}
          focusIndex={safeIndex}
          zone={homeZone}
          source={source}
          status={status}
          now={now}
          onFocus={(index) => {
            setHomeZone("list");
            setFocusIndex(index);
          }}
          onOpen={(index) => {
            setFocusIndex(index);
            setDetailZone("chart");
            setView("detail");
          }}
          onAdd={openSearch}
          onSleep={openGallery}
          onRetry={retry}
        />
      ) : null}
      {view === "detail" && activeQuote ? (
        <DetailScreen
          quote={activeQuote}
          zone={detailZone}
          range={range}
          now={now}
          onBack={() => setView("home")}
          onRange={(next: RangeKey) => {
            const index = RANGE_KEYS.indexOf(next);
            if (index >= 0) setRangeIndex(index);
            setDetailZone("range");
          }}
          onSleep={() => launch("horizon", "detail")}
          onRemove={removeActive}
        />
      ) : null}
      {view === "detail" && !activeQuote ? (
        <div className="flex h-full items-center px-[6vw] text-2xl text-white/70">Chargement de la valeur…</div>
      ) : null}
      {view === "gallery" ? (
        <ModeGallery
          quotes={ordered}
          index={galleryIndex}
          onFocus={setGalleryIndex}
          onLaunch={(next) => launch(next, "home")}
          onBack={() => setView("home")}
        />
      ) : null}
      {view === "sleep" ? (
        <ScreensaverFrame
          quotes={ordered}
          index={sleepIndex}
          mode={mode}
          now={now}
          onAdvance={() => {
            if (symbols.length < 2) return;
            setFocusIndex((index) => (index + 1) % symbols.length);
          }}
        />
      ) : null}
      <SearchDialog
        key={searchEpoch}
        open={searchOpen}
        count={symbols.length}
        onOpenChange={setSearchOpen}
        onPick={pickSymbol}
      />
    </main>
  );
}
