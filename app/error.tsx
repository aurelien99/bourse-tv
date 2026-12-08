"use client";

import { Button } from "@/components/ui/button";

export default function ErrorPage({ reset }: { error: Error & { digest?: string }; reset: () => void }) {
  return (
    <div className="flex h-dvh flex-col justify-center bg-black px-[6vw] text-white">
      <p className="text-sm tracking-[0.18em] text-white/45 uppercase">Bourse</p>
      <h1 className="mt-4 max-w-xl text-4xl font-medium tracking-tight md:text-6xl">
        L’écran n’a pas pu s’afficher
      </h1>
      <p className="mt-4 max-w-lg text-lg text-white/60">
        Le salon reprend dès que les cours répondent.
      </p>
      <Button className="mt-8 h-12 w-fit rounded-full px-6 text-base" onClick={() => reset()}>
        Réessayer
      </Button>
    </div>
  );
}
