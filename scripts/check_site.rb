require 'nokogiri'
require 'json'
require 'uri'
require 'pathname'
require 'yaml'
require 'digest'

root = Pathname.new(ARGV[0] || '_site').realpath
pages = Dir[root.join('**/*.html')]
errors = []
images = 0
origin = YAML.safe_load_file('_config.yaml').fetch('url').delete_suffix('/')
versions = {}
articles = []
indexable = []
redirects = JSON.parse(root.join('redirects.json').read)
JSON.parse(File.read('_data/asset_hashes.json')).each do |path, version|
  errors << "Stale vendor/font hash: #{path}" unless Digest::SHA256.file(path).hexdigest.start_with?(version)
end
pages.each do |file|
  document = Nokogiri::HTML(File.read(file))
  page = Pathname.new(file).relative_path_from(root).to_s
  route = '/' + page.delete_suffix('index.html')
  canonical = document.at_css('link[rel="canonical"]')&.[]('href')
  if (refresh = document.at_css('meta[http-equiv="refresh"]'))
    destination = redirects[route]
    unless destination && canonical == destination && refresh['content'].split(/url=/i).last == destination &&
           destination.start_with?(origin + '/') && !redirects.key?(destination.delete_prefix(origin))
      errors << "#{page}: inconsistent redirect or redirect chain"
    end
    next
  end
  errors << "#{page}: incorrect canonical URL #{canonical}" unless canonical == origin + route
  indexable << origin + route unless document.at_css('meta[name="robots"][content*="noindex"]')
  if document.at_css('.post-body')
    articles << route
    errors << "#{page}: missing article metadata" unless document.at_css('meta[property="og:type"][content="article"]') &&
      document.at_css('meta[property="article:published_time"]') && document.at_css('.post-info time[datetime]')
  end
  errors << "#{page}: expected one main heading" unless document.css('h1').length == 1
  errors << "#{page}: missing main landmark" unless document.at_css('main')
  document.css('[id]').map { |e| e['id'] }.tally.each do |id, count|
    errors << "#{page}: duplicate id #{id}" if count > 1
  end
  document.css('script[type="application/ld+json"],script[type="application/json"]').each do |script|
    begin
      JSON.parse(script.text)
    rescue JSON::ParserError => error
      errors << "#{page}: invalid JSON: #{error.message}"
    end
  end
  document.css('a[href],img[src],script[src],link[href],video[poster],video source[src],meta[property="og:image"]').each do |element|
    attribute = { 'a' => 'href', 'link' => 'href', 'video' => 'poster', 'meta' => 'content' }.fetch(element.name, 'src')
    value = element[attribute].to_s.strip
    if value.empty? || value.match?(/\Ajavascript:/i)
      errors << "#{page}: invalid #{attribute} on #{element.name}"
      next
    end
    # Separate GitHub Pages projects share our hostname. Absolute anchor URLs
    # can point outside this repository, while its generated assets are local.
    value = value.delete_prefix(origin) if element.name != 'a' && value.start_with?(origin + '/')
    next if value.match?(%r{\A(?:https?:|mailto:|tel:|data:|//)}i)
    target, fragment = value.split('#', 2)
    target = URI::DEFAULT_PARSER.unescape(target.split('?', 2).first.to_s)
    path = if target.empty?
      Pathname.new(file)
    elsif target.start_with?('/')
      root.join(target.delete_prefix('/'))
    else
      Pathname.new(file).dirname.join(target)
    end
    path = path.join('index.html') if path.directory?
    unless path.file?
      errors << "#{page}: missing local target #{value}"
      next
    end
    if element.name == 'script' || element['rel'] == 'stylesheet'
      version = versions[path] ||= Digest::SHA256.file(path).hexdigest[0, 12]
      errors << "#{page}: stale asset version #{value}" unless value.end_with?("?v=#{version}")
    end
    if fragment && !fragment.empty? && path.extname == '.html'
      other = path.to_s == file ? document : Nokogiri::HTML(File.read(path))
      id = URI::DEFAULT_PARSER.unescape(fragment)
      errors << "#{page}: missing anchor #{value}" unless other.css('[id]').any? { |e| e['id'] == id }
    end
  end
  document.css('img').each do |image|
    images += 1
    errors << "#{page}: image without alternative text" if image['alt'].nil?
    errors << "#{page}: unsized image #{image['src']}" unless image['width'].to_i.positive? && image['height'].to_i.positive?
  end
  document.css('img[srcset],picture source[srcset]').each do |image|
    image['srcset'].split(',').each do |candidate|
      source = candidate.strip.split.first.to_s
      next if source.start_with?('https:', 'http:', 'data:')
      errors << "#{page}: missing responsive image #{source}" unless root.join(source.delete_prefix('/')).file?
    end
  end
  errors << "#{page}: expected a single stylesheet" unless document.css('link[rel="stylesheet"]').length == 1
  errors << "#{page}: external UI dependency" if document.css('script[src],link[rel="stylesheet"]').any? { |e| (e['src'] || e['href']).to_s.match?(%r{\A(?:https?:)?//}i) }
end

errors << '404 must not be indexed' unless Nokogiri::HTML(File.read(root.join('404.html'))).at_css('meta[name="robots"][content="noindex,follow"]')

# Validate discovery documents against the actual output, including redirect destinations.
sitemap = Nokogiri::XML(root.join('sitemap.xml').read, &:strict).remove_namespaces!
locations = sitemap.xpath('/urlset/url/loc').map(&:text)
errors << 'Sitemap contains duplicate URLs' unless locations.uniq == locations
html_locations = locations.select { |url| url.end_with?('/', '.html') }
errors << 'Sitemap does not match indexable pages' unless html_locations.sort == indexable.sort
redirects.each do |source, destination|
  errors << "Missing redirect destination for #{source}" unless indexable.include?(destination)
end
news = Nokogiri::HTML(root.join('news/index.html').read)
rows = news.css('.news-row').map { |row| row['href'] }
errors << 'News index missing or duplicating articles' unless rows.sort == articles.sort
feed = Nokogiri::XML(root.join('feed.xml').read, &:strict).remove_namespaces!
entries = feed.xpath('/feed/entry')
errors << 'Atom feed does not match recent articles' unless entries.map { |e| e.at_xpath('link')&.[]('href') } ==
  rows.first(entries.size).map { |route| origin + route }
errors << 'Atom feed or author missing' if entries.empty? || entries.any? { |e| e.at_xpath('author/name')&.text.to_s.strip.empty? }

# Membership must not silently disappear during template or ordering changes.
team = Nokogiri::HTML(File.read(root.join('team/index.html')))
profiles = Dir['_members/*.md'].map { |file| YAML.safe_load_file(file) }
names = team.css('.portrait-name, .faculty-name').map { |e| e.text.strip }
errors << 'Team profiles missing or duplicated' unless names.sort == profiles.map { |m| m['name_cn'] }.sort
masters = team.css('[data-member-role="ms"] .portrait-name').map { |e| e.text.strip }
enrolled = profiles.select { |m| m['role'] == 'ms' && m['status'] != 'incoming' }.map { |m| m['name_cn'] }
incoming = profiles.select { |m| m['role'] == 'ms' && m['status'] == 'incoming' }.map { |m| m['name_cn'] }
errors << 'Masters must all appear in the masters grid' unless masters.sort == (enrolled + incoming).sort
errors << 'Incoming members must follow enrolled masters' unless masters.first(enrolled.length).sort == enrolled.sort && masters.last(incoming.length).sort == incoming.sort
joint = profiles.select { |m| m['role'] == 'joint' }.map { |m| m['name_cn'] }
rendered_joint = team.css('[data-member-role="joint"] .portrait-name').map { |e| e.text.strip }
errors << 'Joint students must appear in their own group' unless rendered_joint.sort == joint.sort
errors << 'Team layout unexpectedly changed' unless team.at_css('.faculty-card') && team.at_css('.member-grid-faculty')

# Every publication needs an actual illustration and must remain searchable.
citations = YAML.safe_load_file('_data/citations.yaml')
research = Nokogiri::HTML(File.read(root.join('research/index.html')))
rendered = research.css('#paper-results .citation')
errors << 'Search results missing or duplicating publications' unless rendered.length == citations.length
years = research.css('[data-year-group]').map { |e| e['aria-labelledby'].to_s.delete_prefix('pub-year-') }
expected_years = citations.map { |citation| citation['date'].to_s[0, 4] }.uniq.sort.reverse
errors << 'Publications must stay grouped by year' unless years == expected_years
citations.each do |citation|
  errors << "Publication missing its image: #{citation['title']}" if citation['image'].to_s.empty? || citation.key?('iamge')
end
rendered.each do |citation|
  errors << 'Publication must expose its venue category to search' if citation['data-search-category'].to_s.strip.empty?
  begin
    aliases = JSON.parse(citation['data-search-aliases'].to_s)
    errors << 'Search aliases must be a name map' unless aliases.is_a?(Hash) && aliases.values.all? { |name| name.is_a?(String) }
  rescue JSON::ParserError
    errors << 'Publication has invalid search aliases'
  end
  thumbnail = citation.at_css('.citation-image img')
  errors << 'Publication missing its preview image' if !thumbnail || thumbnail['src'].to_s.include?('fallback')
  preview = citation.at_css('a[data-lightbox][href]')
  errors << 'Publication must link to the original image' unless preview && !preview['href'].include?('/thumbnails/')
end

puts "Checked #{pages.length} HTML pages, #{images} image occurrences, local links/anchors, metadata, asset versions, sitemap, Atom feed, #{articles.size} news articles and #{profiles.length} team profiles."
abort errors.join("\n") unless errors.empty?
puts 'PASS'
