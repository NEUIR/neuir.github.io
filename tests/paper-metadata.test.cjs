const { test } = require('node:test');
const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');

test('paper badges, searchable categories and published statistics share one classification', () => {
  const fixture = {
    ccf: { a_publishers: ['Proceedings of ACL'], b_publishers: ['Proceedings of EMNLP', 'Journal of Example'] },
    citations: [
      { title: 'First', publisher: 'Proceedings of ACL (Findings)', date: '2024-01-01' },
      { title: 'Second', publisher: 'Proceedings of EMNLP (Findings)', date: '2025-01-01' },
      { title: 'Third', publisher: 'Journal of Example', date: '2025-04-01', status: 'published' },
      { title: 'Fourth', publisher: 'Proceedings of ACL', date: '2027-01-01', status: 'accepted' },
      { title: 'Fifth', publisher: 'arXiv', date: '2020-01-01', status: 'preprint' },
      { title: 'Sixth', publisher: 'Lab', date: '2021-01-01', status: 'report' }
    ]
  };
  const result = execFileSync('bundle', ['exec', 'ruby', '-rjekyll', '-rjson', '-r./_plugins/papers', '-e', `
    site = Jekyll::Site.new(Jekyll.configuration("quiet" => true, "safe" => true, "disable_disk_cache" => true))
    site.data.merge!(JSON.parse(STDIN.read))
    Jekyll::PaperGenerator.new.generate(site)
    puts JSON.generate([site.data["paper_stats"], site.pages.map { |page| page.data["citation"] }])
  `], { input: JSON.stringify(fixture), encoding: 'utf8', stdio: 'pipe' });
  const [stats, papers] = JSON.parse(result);
  assert.deepEqual(stats, { total: 6, published: 3, ccf_a: 1, journal: 1, year_from: 2024 });
  assert.deepEqual(papers.map(p => p.ccf_level), ['A', 'B', 'B', 'A', null, null]);
  assert.match(papers[0].search_category, /conference 已发表 published/);
  assert.match(papers[2].search_category, /journal 已发表 published/);
  assert.match(papers[3].search_category, /conference 已录用 accepted/);
  assert.equal(papers[4].search_category, '预印本 preprint');
  assert.equal(papers[5].search_category, '技术报告 technical report');
});

test('list and detail templates preserve literal model tokens, quotes and abstract breaks', () => {
  const { JSDOM } = require('jsdom');
  const paper = {
    title: 'Learning <CLS> & "quotes" </script>', authors: ['Example <Researcher>'],
    date: '2025-01-01', publisher: 'Proceedings of ACL (Findings)',
    description: 'Using <CLS> & <SEP>.', abstract: 'Use <CLS>.\n\nRead <SEP>.',
    image: 'images/projects/example.webp', link: 'https://example.org/?paper=demo&lang=en'
  };
  const result = execFileSync('bundle', ['exec', 'ruby', '-rjekyll', '-rjson', '-e', `
    site = Jekyll::Site.new(Jekyll.configuration("quiet" => true, "plugins" => [], "disable_disk_cache" => true))
    site.read
    site.data["citations"] = [JSON.parse(STDIN.read)]
    site.generate
    pages = [site.pages.find { |p| p.url == "/research/" }, site.pages.find { |p| p.data["layout"] == "paper" }]
    puts JSON.generate(pages.map { |page| Jekyll::Renderer.new(site, page).run })
  `], { input: JSON.stringify(paper), encoding: 'utf8', stdio: 'pipe' });
  const [list, detail] = JSON.parse(result).map(html => new JSDOM(html).window.document);
  assert.equal(list.querySelector('.citation-title').textContent.trim(), paper.title);
  assert.equal(list.querySelector('.citation-authors').textContent.trim(), paper.authors[0]);
  assert.equal(list.querySelector('.citation-description').textContent.trim(), paper.description);
  assert.equal(list.querySelector('.citation-image img').alt, paper.title);
  assert.equal(list.querySelector('.citation-image').getAttribute('href'), '/' + paper.image);
  assert.equal(detail.querySelector('.paper-title').textContent.trim(), paper.title);
  assert.equal(detail.querySelector('.post-breadcrumb [aria-current]').textContent, paper.title);
  assert.ok(detail.title.startsWith(paper.title));
  const data = JSON.parse(detail.querySelector('script[type="application/ld+json"]').textContent);
  assert.equal(data.headline, paper.title);
  assert.ok(data.image.endsWith(paper.image));
  assert.equal(detail.querySelector('.paper-note-block p').textContent.trim(), paper.abstract);
  assert.equal(detail.querySelectorAll('.paper-note-block p br').length, 2);
  assert.equal(detail.querySelector('.paper-action-primary').href, paper.link);
  assert.equal(list.querySelector('.ccf-badge').textContent, detail.querySelector('.ccf-badge').textContent);
});
