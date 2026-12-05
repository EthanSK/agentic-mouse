// Open the canonical section requested by a guide link, without changing focus. — GPT-6.1 Sol
function revealSection() {
  let id;
  try { id = decodeURIComponent(location.hash.slice(1)); } catch { return; }
  const target = document.getElementById(id);
  if (!target) return;
  for (let element = target; element; element = element.parentElement) {
    if (element instanceof HTMLDetailsElement) element.open = true;
  }
  target.scrollIntoView();
}
addEventListener("hashchange", revealSection);
revealSection();
