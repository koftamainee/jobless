(() => {
  const root = document.documentElement;
  const system = matchMedia("(prefers-color-scheme: dark)");
  let choice;
  try {
    choice = localStorage.getItem("theme");
  } catch {
    // Storage can be disabled.
  }

  function applyTheme() {
    const dark = choice === "dark" || (choice !== "light" && system.matches);
    root.dataset.theme = dark ? "dark" : "light";
    document.querySelector(".theme-toggle")?.setAttribute("aria-pressed", String(dark));
  }

  applyTheme();
  system.addEventListener("change", applyTheme);
  document.addEventListener("DOMContentLoaded", () => {
    const button = document.querySelector(".theme-toggle");
    applyTheme();
    button.hidden = false;
    button.addEventListener("click", () => {
      choice = root.dataset.theme === "dark" ? "light" : "dark";
      applyTheme();
      try {
        localStorage.setItem("theme", choice);
      } catch {
        // Keep the selection for this page.
      }
    });
  });
})();
