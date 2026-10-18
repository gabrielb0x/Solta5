/* Light/dark theme toggle. The default is the system theme
   (prefers-color-scheme, see style.css); an explicit choice via the button is
   saved in localStorage and overrides the system on subsequent visits. */
(function () {
  const KEY = "scooter_theme";
  const btn = document.getElementById("theme-toggle");
  const root = document.documentElement;

  function systemPrefersLight() {
    return window.matchMedia && window.matchMedia("(prefers-color-scheme: light)").matches;
  }

  function effectiveTheme() {
    return root.getAttribute("data-theme") || (systemPrefersLight() ? "light" : "dark");
  }

  function paintIcon() {
    btn.textContent = effectiveTheme() === "light" ? "☀️" : "🌙";
  }

  btn.addEventListener("click", () => {
    const next = effectiveTheme() === "light" ? "dark" : "light";
    root.setAttribute("data-theme", next);
    try { localStorage.setItem(KEY, next); } catch (e) {}
    paintIcon();
  });

  paintIcon();
})();
