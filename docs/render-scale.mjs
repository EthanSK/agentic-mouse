// Keep the hardware detail and lighting intact. Only change the drawing resolution after sustained lag. — GPT-6.3 Astra
const storageKey = "agentic-mouse:stage:v1";

export function renderScale(maximum, apply) {
  const full = Math.min(maximum, 2);
  let ratio = full;
  try {
    const saved = Number(localStorage.getItem(storageKey));
    if (saved >= 1 && saved <= full) ratio = saved;
  } catch { /* A private browsing session can run at full detail. */ }
  apply(ratio);

  // Idle motion is capped at 30 fps. Ignore breaks between gestures and never treat a single stall as a slow GPU. — GPT-6.3 Astra
  let last = 0, count = 0, elapsed = 0;
  return function measure(now) {
    const interval = now - last;
    last = now;
    if (interval > 200 || interval <= 0) {
      elapsed = count = 0;
      return;
    }
    elapsed += interval;
    if (++count < 90) return;
    const average = elapsed / count;
    elapsed = count = 0;
    const next = average > 62 ? Math.max(Math.min(1, full), ratio - .25)
      : average < 41 ? Math.min(full, ratio + .25) : ratio;
    if (next === ratio) return;
    ratio = next;
    apply(ratio);
    try { localStorage.setItem(storageKey, String(ratio)); } catch { /* Session only. */ }
  };
}
