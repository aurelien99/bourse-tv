import type { ComponentProps } from "react";
import { Button } from "@/components/ui/button";
import { cn } from "@/lib/utils";

export function TvButton({
  focused = false,
  className,
  type = "button",
  ...props
}: ComponentProps<typeof Button> & { focused?: boolean }) {
  return (
    <Button
      type={type}
      className={cn(
        "h-11 rounded-full px-4 text-base tracking-tight md:h-12 md:px-6",
        focused && "ring-2 ring-white ring-offset-2 ring-offset-black",
        className,
      )}
      {...props}
    />
  );
}
