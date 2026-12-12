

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


// GA4 plus bounded interaction and field-performance measurement.
// Local previews never load Google or send traffic. ?analytics_debug=1 keeps
// a small, sanitized event log locally for QA without changing that rule.
{
  const node = document.getElementById("site-analytics-config");
  let config;
  try { config = JSON.parse(node?.textContent || "null"); } catch {}
  if (config?.measurementId) {
    const debug = new URLSearchParams(location.search).get("analytics_debug") === "1";
    const enabled = config.production && Array.isArray(config.hosts) && config.hosts.includes(location.hostname)
      && navigator.doNotTrack !== "1" && navigator.globalPrivacyControl !== true;
    const cleanURL = (value) => {
      try {
        const url = new URL(value, location.href);
        if (!/^https?:$/.test(url.protocol)) return "";
        return url.origin + url.pathname.replace(/[^/\s]+@[^/\s]+/g, "redacted");
      } catch { return ""; }
    };
    const events = [];
    const locationURL = cleanURL(location.href);
    const emit = (name, params = {}) => {
      const data = { page_location: locationURL, site_id: "neuir", ...params };
      if (debug) {
        events.push({ name, params: data });
        if (events.length > 200) events.shift();
      }
      if (enabled) window.gtag("event", name, { ...data, ...(debug ? {debug_mode:true} : {}), transport_type: "beacon" });
    };
    window.siteAnalytics = { enabled, debug, events };

    if (enabled) {
      window.dataLayer = window.dataLayer || [];
      window.gtag = window.gtag || function () { window.dataLayer.push(arguments); };
      window.gtag("js", new Date());
      window.gtag("config", config.measurementId, {
        send_page_view: false,
        page_location: locationURL,
        page_referrer: cleanURL(document.referrer),
        allow_google_signals: false,
        allow_ad_personalization_signals: false,
        ...(debug ? { debug_mode: true } : {})
      });
      const tag = document.createElement("script");
      tag.async = true;
      tag.src = `https://www.googletagmanager.com/gtag/js?id=${encodeURIComponent(config.measurementId)}`;
      document.head.appendChild(tag);
    }

    const initialize = () => {
      emit("page_view", { page_title: document.title });
      if (!enabled && !debug) return;

      document.addEventListener("click", (event) => {
        const link = event.target.closest("a[href]");
        if (!link) return;
        if (link.dataset?.searchClear !== undefined || (event.defaultPrevented && link.dataset?.lightbox !== undefined)) return;
        const href = link.getAttribute("href");
        const context = link.closest("nav") ? "navigation"
          : link.closest(".portrait") ? "member_homepage"
          : link.closest(".citation") ? "publication"
          : link.closest(".project-entry") ? "project"
          : link.closest("footer") ? "footer" : "content";
        if (/^mailto:/i.test(href)) return emit("contact_click", { contact_method: "email", context });
        if (/^tel:/i.test(href)) return emit("contact_click", { contact_method: "phone", context });
        const sanitized = cleanURL(link.href);
        if (!sanitized) return;
        const target = new URL(sanitized);
        emit("link_click", {
          context,
          link_domain: target.hostname,
          link_path: target.pathname,
          outbound: target.origin !== location.origin,
          same_page: target.pathname === location.pathname && target.origin === location.origin,
          download: /\.(pdf|zip|pptx?|docx?|xlsx?|csv|tar|gz)$/i.test(target.pathname)
        });
      });

      document.addEventListener("themechange", event => emit("theme_change", event.detail));
      document.addEventListener("navigationtoggle", event => emit("navigation_toggle", event.detail));
      document.addEventListener("imageopen", event => emit("image_open", { image_path: event.detail.imagePath }));
      let searched = false;
      document.addEventListener("sitesearch", event => {
        const { queryLength, results, total } = event.detail;
        if (queryLength) {
          searched = true;
          emit("site_search", { query_length: queryLength, result_count: results, total_count: total });
        } else if (searched) {
          searched = false;
          emit("search_clear");
        }
      });

      const milestones = new Set();
      let maxDepth = 0;
      let scrollPending = false;
      const measureScroll = () => {
        scrollPending = false;
        const height = document.documentElement.scrollHeight;
        maxDepth = Math.max(maxDepth, Math.min(100, Math.round((scrollY + innerHeight) / height * 100)));
        if (scrollY <= 0 || height <= innerHeight) return;
        for (const depth of [25, 50, 75, 90, 100]) {
          if (maxDepth >= depth && !milestones.has(depth)) {
            milestones.add(depth);
            emit("scroll_depth", { percent_scrolled: depth });
          }
        }
      };
      addEventListener("scroll", () => {
        if (!scrollPending) { scrollPending = true; requestAnimationFrame(measureScroll); }
      }, { passive: true });
      measureScroll();

      if ("IntersectionObserver" in window) {
        const observer = new IntersectionObserver(entries => {
          for (const entry of entries) if (entry.isIntersecting) {
            emit("section_view", { section_id: entry.target.id || entry.target.textContent.trim().slice(0, 80) });
            observer.unobserve(entry.target);
          }
        }, { threshold: 1 });
        document.querySelectorAll("main h2").forEach(heading => observer.observe(heading));
      }

      let activeMs = 0;
      let activeSince = document.hidden ? null : performance.now();
      let timer;
      let nextMilestone = 0;
      const readingMilestones = [15, 30, 60, 120, 300];
      const activeTime = () => activeMs + (activeSince === null ? 0 : performance.now() - activeSince);
      const scheduleReading = () => {
        clearTimeout(timer);
        if (activeSince === null || nextMilestone >= readingMilestones.length) return;
        const seconds = readingMilestones[nextMilestone];
        timer = setTimeout(() => {
          emit("reading_time", { active_seconds: seconds, percent_scrolled: maxDepth });
          nextMilestone++;
          scheduleReading();
        }, Math.max(0, seconds * 1000 - activeTime()));
      };
      const flushReading = () => {
        if (activeSince !== null) activeMs += performance.now() - activeSince;
        activeSince = null;
        clearTimeout(timer);
      };
      document.addEventListener("visibilitychange", () => {
        if (document.hidden) flushReading();
        else { activeSince = performance.now(); scheduleReading(); }
      });
      addEventListener("pagehide", () => {
        flushReading();
        emit("page_engagement", { active_seconds: Math.round(activeMs / 1000), percent_scrolled: maxDepth });
      });
      addEventListener("pageshow", event => {
        if (event.persisted) { activeSince = document.hidden ? null : performance.now(); scheduleReading(); }
      });
      scheduleReading();

      const vitals = document.createElement("script");
      vitals.src = config.vitalsPath;
      vitals.async = true;
      vitals.onload = () => {
        const report = metric => emit("web_vitals", {
          metric_name: metric.name,
          metric_value: Number(metric.value.toFixed(4)),
          metric_delta: Number(metric.delta.toFixed(4)),
          metric_id: metric.id,
          metric_rating: metric.rating,
          navigation_type: metric.navigationType
        });
        for (const name of ["onCLS", "onINP", "onLCP", "onFCP", "onTTFB"]) window.webVitals?.[name]?.(report);
      };
      document.head.appendChild(vitals);
    };
    if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", initialize, { once: true });
    else initialize();

    if (enabled || debug) {
      let errorCount = 0;
      addEventListener("error", event => {
        if (errorCount++ >= 5) return;
        emit("site_error", {
          error_kind: event.target?.tagName ? "resource" : "javascript",
          source_url: cleanURL(event.filename || event.target?.src || event.target?.href || ""),
          line_number: event.lineno || 0
        });
      }, true);
      addEventListener("unhandledrejection", () => {
        if (errorCount++ < 5) emit("site_error", { error_kind: "promise" });
      });
    }
  }
}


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


// Keep project resources usable when a remote badge service is unavailable.
{
  const fallback = image => {
    if (image instanceof HTMLImageElement) image.closest('.project-shield')?.classList.add('is-unavailable');
  };
  document.addEventListener('error', event => fallback(event.target), true);
  document.addEventListener('DOMContentLoaded', () => {
    document.querySelectorAll('.project-shield img').forEach(image => {
      if (image.complete && !image.naturalWidth) fallback(image);
    });
  });
}


{
  const restorePaperSearch = () => {
    const link = document.querySelector('[data-paper-return]');
    if (!link || !document.referrer) return;

    const source = new URL(document.referrer);
    const target = new URL(link.href);
    if (source.origin !== target.origin || source.pathname !== target.pathname) return;

    const search = source.searchParams.get('search');
    if (!search) return;
    target.searchParams.set('search', search);
    for (const crumb of document.querySelectorAll('.post-breadcrumb a[href]')) {
      if (crumb.href === link.href) crumb.href = target.href;
    }
    link.href = target.href;
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', restorePaperSearch, { once: true });
  } else {
    restorePaperSearch();
  }
}


