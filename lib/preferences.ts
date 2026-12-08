"use client";

import { useSyncExternalStore } from "react";
import { isScreensaverMode } from "@/lib/ranges";
import { parseSymbols } from "@/lib/symbols";
import type { ScreensaverMode } from "@/lib/types";

const FAVORITES_KEY = "bourse-tv-favorites";
const MODE_KEY = "bourse-tv-mode";
const listeners = new Set<() => void>();
const parsedFavorites = new Map<string, string[]>();

function emit() {
  for (const listener of listeners) listener();
}

function subscribe(listener: () => void) {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

function readRaw(key: string): string {
  try {
    return localStorage.getItem(key) ?? "";
  } catch {
    return "";
  }
}

function favoritesFrom(raw: string): string[] {
  const cached = parsedFavorites.get(raw);
  if (cached) return cached;
  let symbols: string[] = [];
  try {
    const parsed: unknown = JSON.parse(raw);
    if (Array.isArray(parsed)) {
      symbols = parseSymbols(
        parsed.filter((item): item is string => typeof item === "string").join(","),
      );
    }
  } catch {
    symbols = [];
  }
  parsedFavorites.set(raw, symbols);
  return symbols;
}

export function useFavoriteSymbols(defaults: readonly string[]): readonly string[] {
  const raw = useSyncExternalStore(
    subscribe,
    () => readRaw(FAVORITES_KEY),
    () => "",
  );
  if (!raw) return defaults;
  const parsed = favoritesFrom(raw);
  return parsed.length > 0 ? parsed : defaults;
}

export function writeStoredFavorites(symbols: readonly string[]) {
  localStorage.setItem(FAVORITES_KEY, JSON.stringify(symbols));
  emit();
}

export function useStoredMode(): ScreensaverMode {
  const raw = useSyncExternalStore(
    subscribe,
    () => readRaw(MODE_KEY),
    () => "",
  );
  return isScreensaverMode(raw) ? raw : "shuffle";
}

export function writeStoredMode(mode: ScreensaverMode) {
  localStorage.setItem(MODE_KEY, mode);
  emit();
}
