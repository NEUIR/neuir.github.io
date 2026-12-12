// Enhance ordinary image links only when a native modal is available.
{
  document.addEventListener("DOMContentLoaded", () => {
    const links = document.querySelectorAll("a[data-lightbox]");
    if (!links.length) return;
    const dialog = document.createElement("dialog");
    if (!dialog.showModal) return;

    for (const link of links) link.setAttribute("aria-haspopup", "dialog");
    dialog.className = "lightbox";
    dialog.setAttribute("aria-label", "图片预览");
    dialog.innerHTML = `
      <button type="button" class="lightbox-close" aria-label="关闭图片预览" autofocus>×</button>
      <img alt="">
      <span class="lightbox-error" role="status"></span>
      <a class="lightbox-original" target="_blank" rel="noopener">查看原图 ↗</a>`;
    document.body.appendChild(dialog);
    const image = dialog.querySelector("img");
    const message = dialog.querySelector(".lightbox-error");
    const original = dialog.querySelector("a");
    let opener;

    image.addEventListener("error", () => {
      if (!dialog.open) return;
      image.hidden = true;
      message.textContent = "图片加载失败，请稍后重试。";
    });
    dialog.addEventListener("click", event => {
      if (event.target === dialog || event.target === image || event.target.closest(".lightbox-close")) dialog.close();
    });
    dialog.addEventListener("close", () => {
      if (dialog.open) return;
      image.removeAttribute("src");
      opener?.focus({ preventScroll: true });
    });
    const preview = event => {
      const trigger = event.target.closest("a[data-lightbox]");
      if (!trigger || dialog.open || event.defaultPrevented ||
          event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
      event.preventDefault();
      opener = trigger;
      message.textContent = "";
      image.hidden = false;
      image.alt = trigger.querySelector("img")?.alt || "图片预览";
      original.href = trigger.href;
      image.src = trigger.href;
      dialog.showModal();
      document.dispatchEvent(new CustomEvent("imageopen", {
        detail: { imagePath: trigger.pathname }
      }));
    };
    // Intercept before delegated click analytics. Enter activates links natively.
    document.addEventListener("click", preview, true);
    document.addEventListener("keydown", event => {
      if (event.key === " " && !event.repeat) preview(event);
    });
  });
}
