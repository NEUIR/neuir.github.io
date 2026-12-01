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
    link.href = target.href;
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', restorePaperSearch, { once: true });
  } else {
    restorePaperSearch();
  }
}
