"use client";

import { useEffect, useState, useSyncExternalStore } from "react";
import { cn } from "@/lib/utils";
import { formatTimeLeft } from "@/lib/utils/auctionHelpers";
import { isPast, parseISO } from "date-fns";

interface CountdownTimerProps {
  endedAt: string;
  onExpire?: () => void;
  className?: string;
}

const subscribeNoop = () => () => {};

/**
 * 경매 종료까지 남은 시간을 실시간으로 표시한다.
 * SSR 하이드레이션 불일치를 방지하기 위해 마운트 후 렌더링한다.
 */
export function CountdownTimer({
  endedAt,
  onExpire,
  className,
}: CountdownTimerProps) {
  // 서버 렌더·하이드레이션 중에는 false, 클라이언트에서는 true
  const mounted = useSyncExternalStore(
    subscribeNoop,
    () => true,
    () => false,
  );
  const [timeLeft, setTimeLeft] = useState(() => formatTimeLeft(endedAt));

  // endedAt이 바뀌면 남은 시간을 즉시 다시 계산한다 (렌더 중 이전 값과 비교해 조정)
  const [prevEndedAt, setPrevEndedAt] = useState(endedAt);
  if (prevEndedAt !== endedAt) {
    setPrevEndedAt(endedAt);
    setTimeLeft(formatTimeLeft(endedAt));
  }

  useEffect(() => {
    if (!mounted) return;
    const tick = () => {
      const label = formatTimeLeft(endedAt);
      setTimeLeft(label);
      if (isPast(parseISO(endedAt))) {
        onExpire?.();
        clearInterval(id);
      }
    };
    const id = setInterval(tick, 1_000);
    return () => clearInterval(id);
  }, [endedAt, mounted, onExpire]);

  if (!mounted) return null;

  const isExpired = timeLeft === "종료됨";
  return (
    <span
      className={cn(
        "text-sm font-medium",
        isExpired ? "text-muted-foreground" : "text-[var(--color-brand-600)]",
        className,
      )}
    >
      {timeLeft}
    </span>
  );
}
