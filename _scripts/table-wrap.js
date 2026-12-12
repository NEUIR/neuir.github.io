// Only overflowing tables need a keyboard stop and a scrollable region.
{
  document.addEventListener("DOMContentLoaded", () => {
    const tables = document.querySelectorAll("table:not(table table)");
    if (!tables.length) return;
    const update = table => {
      const wrapper = table.parentElement;
      if (wrapper.scrollWidth > wrapper.clientWidth) {
        wrapper.tabIndex = 0;
        wrapper.setAttribute("role", "region");
        const label = table.closest("[data-table-label]")?.dataset.tableLabel || "表格";
        wrapper.setAttribute("aria-label", label + "（可横向滚动）");
      } else {
        for (const attr of ["tabindex", "role", "aria-label"]) wrapper.removeAttribute(attr);
      }
    };
    const observer = window.ResizeObserver && new ResizeObserver(entries => {
      for (const {target} of entries) update(target.matches("table") ? target : target.firstElementChild);
    });
    for (const table of tables) {
      const wrapper = document.createElement("div");
      wrapper.style.overflowX = "auto";
      table.style.overflowWrap = "normal";
      table.before(wrapper);
      wrapper.append(table);
      observer?.observe(wrapper);
      observer?.observe(table);
    }
    if (!observer) {
      tables.forEach(update);
      window.addEventListener("resize", () => tables.forEach(update));
    }
  });
}
