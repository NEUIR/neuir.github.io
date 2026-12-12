require 'digest'

# Fingerprint the compiled output, after Liquid has assembled the JS modules
# and Sass has resolved its imports. Content-only releases can reuse cached files.
Jekyll::Hooks.register :site, :post_render do |site|
  baseurl = site.baseurl.to_s.chomp('/')
  versions = {}
  site.pages.each do |asset|
    next unless %w[.css .js].include?(asset.output_ext) && asset.output
    versions[baseurl + asset.url] = Digest::SHA256.hexdigest(asset.output)[0, 12]
  end
  # The 404 search script is served directly, outside the JS bundles.
  search = '/_scripts/site-search.js'
  versions[baseurl + search] = Digest::SHA256.file(site.in_source_dir(search)).hexdigest[0, 12]

  references = /\b(src|href)="(#{Regexp.union(versions.keys)})"/
  (site.pages + site.documents).each do |page|
    next unless page.output_ext == '.html' && !page.output.to_s.empty?
    page.output = page.output.gsub(references) { %(#{$1}="#{$2}?v=#{versions.fetch($2)}") }
  end

  # Jekyll always recompiles Sass and the two regenerate: true JS bundles.
  # Make pages using these includes follow changes to the bundle sources too.
  next unless site.incremental?
  {
    'scripts.html' => %w[_scripts/*.js assets/js/*.js _data/asset_hashes.json],
    'styles.html' => %w[_styles/*.scss assets/css/*.scss]
  }.each do |template, inputs|
    include_path = site.in_source_dir('_includes', template)
    Dir.glob(inputs, base: site.source).each do |input|
      site.regenerator.add_dependency(include_path, site.in_source_dir(input))
    end
  end
end
