export function BootScreen() {
  return (
    <div className="flex h-dvh flex-col bg-black px-[4vw] py-[4vh] text-white">
      <div className="flex items-center gap-3">
        <Mark />
        <p className="text-3xl font-medium tracking-tight">Bourse</p>
      </div>
      <div className="mt-10 flex flex-1 flex-col gap-3">
        {Array.from({ length: 6 }, (_, index) => (
          <div key={index} className="h-16 animate-pulse rounded-2xl bg-white/[0.06]" />
        ))}
      </div>
    </div>
  );
}

export function Mark() {
  return (
    <svg width="26" height="26" viewBox="0 0 26 26" aria-hidden>
      <path
        d="M3 18 L9 12 L13 15 L23 5"
        fill="none"
        stroke="#30d158"
        strokeWidth="2.4"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  );
}
