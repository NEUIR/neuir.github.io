/*
  manages light/dark mode.
*/

{
  const onLoad = () => {
    // update toggle button to match loaded mode
    const toggle = document.querySelector(".dark-toggle");
    if (toggle) toggle.checked = document.documentElement.dataset.dark === "true";
  };

  // after page loads
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", onLoad, { once: true });
  else onLoad();

  // Cached pages and other tabs can outlive a preference change.
  const restore = () => {
    try {
      document.documentElement.dataset.dark = window.localStorage.getItem("dark-mode") === "true";
    } catch {
      // Keep the in-page choice when storage is unavailable.
    }
    onLoad();
  };
  window.addEventListener("pageshow", event => { if (event.persisted) restore(); });
  window.addEventListener("storage", event => {
    if (event.key === "dark-mode" || event.key === null) restore();
  });

  // when user toggles mode button
  window.onDarkToggleChange = (event) => {
    const value = event.target.checked;
    document.documentElement.dataset.dark = value;
    try { window.localStorage.setItem("dark-mode", value); } catch {}
    document.dispatchEvent(new CustomEvent("themechange", { detail: { theme: value ? "dark" : "light" } }));
  };
}
