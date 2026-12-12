{
  document.addEventListener("DOMContentLoaded", () => {
    // Native fragment navigation also handles repeated jumps, keyboard focus
    // and history restoration. Reserve space only for a pinned header.
    const header = document.querySelector("header:not([data-big])");
    if (header) {
      const updateOffset = () => {
        const height = getComputedStyle(header).position === "sticky" ? header.offsetHeight : 0;
        document.documentElement.style.scrollPaddingTop = (height + 12) + "px";
      };
      updateOffset();
      if (window.ResizeObserver) new ResizeObserver(updateOffset).observe(header);
      else window.addEventListener("resize", updateOffset);
    }

    for (const heading of document.querySelectorAll("main :is(h2,h3,h4,h5,h6)[id]")) {
      if (heading.closest("a") || heading.querySelector(".anchor")) continue;
      const link = document.createElement("a");
      link.classList.add("icon", "fa-solid", "fa-link", "anchor");
      link.href = "#" + encodeURIComponent(heading.id);
      link.setAttribute("aria-label", `跳转到“${heading.textContent.trim()}”小节`);
      heading.append(link);
    }
  });
}
