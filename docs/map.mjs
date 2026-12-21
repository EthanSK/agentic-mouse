// Filter the built-in reference in place, so the same map still works without JavaScript. — GPT-6.3 Astra
const filter = document.querySelector(".map-filter");
const input = filter.querySelector("input");
const status = filter.querySelector("output");
const modes = Array.from(document.querySelectorAll(".maps details"), details => ({
  details,
  name: details.querySelector("summary").textContent.toLowerCase(),
  rows: Array.from(details.querySelectorAll("tbody tr"), row => ({
    row,
    text: Array.from(row.cells, cell => cell.textContent).join(" ").toLowerCase(),
  })),
  wasOpen: details.open,
}));
let searching = false;

// Restore the reader's open sections when they clear a search. — GPT-6.3 Astra
function filterMap() {
  const words = input.value.trim().toLowerCase().split(/\s+/).filter(Boolean);
  let matches = 0;
  for (const mode of modes) {
    if (!searching) mode.wasOpen = mode.details.open;
    let found = false;
    for (const { row, text } of mode.rows) {
      row.hidden = !words.every(word => mode.name.includes(word) || text.includes(word));
      if (!row.hidden) {
        matches += 1;
        found = true;
      }
    }
    mode.details.open = words.length ? found : mode.wasOpen;
    mode.details.hidden = !found;
  }
  searching = words.length > 0;
  status.textContent = !searching ? "" : matches === 0 ? "No matching controls" :
    matches === 1 ? "1 match" : matches + " matches";
}

filter.hidden = false;
input.addEventListener("input", filterMap);
filterMap();
