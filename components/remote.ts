"use client";

import { useEffect, useRef } from "react";

export type RemoteKey = "ArrowUp" | "ArrowDown" | "ArrowLeft" | "ArrowRight" | "Enter" | "Escape";

function isRemoteKey(value: string): value is RemoteKey {
  return (
    value === "ArrowUp" ||
    value === "ArrowDown" ||
    value === "ArrowLeft" ||
    value === "ArrowRight" ||
    value === "Enter" ||
    value === "Escape"
  );
}

export function useRemote(enabled: boolean, onKey: (key: RemoteKey) => void) {
  const onKeyRef = useRef(onKey);
  useEffect(() => {
    onKeyRef.current = onKey;
  });

  useEffect(() => {
    if (!enabled) return;
    function handle(event: KeyboardEvent) {
      const target = event.target;
      if (target instanceof HTMLElement && (target.tagName === "INPUT" || target.tagName === "TEXTAREA")) return;
      const key = event.key === "Backspace" ? "Escape" : event.key;
      if (!isRemoteKey(key)) return;
      event.preventDefault();
      onKeyRef.current(key);
    }
    window.addEventListener("keydown", handle);
    return () => window.removeEventListener("keydown", handle);
  }, [enabled]);
}
