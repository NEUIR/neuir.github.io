{
  document.addEventListener("DOMContentLoaded", () => {
    const toggle = document.querySelector(".nav-toggle");
    const nav = document.getElementById("primary-navigation");
    if (!toggle || !nav) return;

    const expanded = () => toggle.getAttribute("aria-expanded") === "true";
    const setExpanded = value => {
      if (expanded() === value) return;
      toggle.setAttribute("aria-expanded", String(value));
      document.dispatchEvent(new CustomEvent("navigationtoggle", { detail: { expanded: value } }));
    };
    const close = () => setExpanded(false);
    toggle.addEventListener("click", () => setExpanded(!expanded()));
    document.addEventListener("click", event => {
      if (!toggle.contains(event.target)) close();
    });
    document.addEventListener("focusin", event => {
      if (!toggle.contains(event.target) && !nav.contains(event.target)) close();
    });
    document.addEventListener("keydown", event => {
      if (event.key === "Escape" && expanded()) {
        close();
        toggle.focus();
      }
    });

    // Reset the drawer when crossing the CSS breakpoint or restoring a cached page.
    window.addEventListener("resize", () => {
      if (expanded() && getComputedStyle(toggle).display === "none") close();
    });
    window.addEventListener("pagehide", close);
  });
}
