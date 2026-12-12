// A shared text-only tooltip for pointer and keyboard users.
{
  document.addEventListener("DOMContentLoaded", () => {
    const tip = document.createElement("div");
    tip.id = "site-tooltip";
    tip.setAttribute("role", "tooltip");
    tip.hidden = true;
    document.body.append(tip);
    let current, timer;

    const hide = () => {
      clearTimeout(timer);
      if (tip.hidden) return;
      if (current) {
        const ids = (current.getAttribute("aria-describedby") || "").split(/\s+/)
          .filter(id => id && id !== tip.id);
        if (ids.length) current.setAttribute("aria-describedby", ids.join(" "));
        else current.removeAttribute("aria-describedby");
      }
      current = null;
      tip.hidden = true;
    };
    const leave = () => {
      clearTimeout(timer);
      timer = setTimeout(hide, 150);
    };
    const show = target => {
      hide();
      current = target;
      tip.textContent = target.dataset.tooltip.trim();
      tip.dataset.dark = target.closest("[data-dark]")?.dataset.dark !== "true";
      tip.style.left = "0";
      tip.hidden = false;
      const box = target.getBoundingClientRect();
      const left = box.left + (box.width - tip.offsetWidth) / 2;
      tip.style.left = Math.max(8, Math.min(left, document.documentElement.clientWidth - tip.offsetWidth - 8)) + "px";
      const above = box.top - tip.offsetHeight - 8;
      tip.style.top = (above >= 8 ? above : box.bottom + 8) + "px";
      const previous = target.getAttribute("aria-describedby") || "";
      target.setAttribute("aria-describedby", (previous + " " + tip.id).trim());
    };

    for (const target of document.querySelectorAll("[data-tooltip]")) {
      if (!target.dataset.tooltip.trim()) continue;
      target.addEventListener("pointerenter", event => {
        if (event.pointerType === "touch") return;
        clearTimeout(timer);
        timer = setTimeout(() => show(target), 200);
      });
      target.addEventListener("pointerleave", leave);
      target.addEventListener("focus", () => {
        if (target.matches(":focus-visible")) show(target);
      });
      target.addEventListener("blur", hide);
      target.addEventListener("click", hide);
    }
    tip.addEventListener("pointerenter", () => clearTimeout(timer));
    tip.addEventListener("pointerleave", leave);
    document.addEventListener("keydown", event => { if (event.key === "Escape") hide(); });
    window.addEventListener("resize", hide);
    window.addEventListener("scroll", hide, { passive: true });
  });
}
