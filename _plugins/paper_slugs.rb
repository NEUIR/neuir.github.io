module PaperSlugs
  FORMAT = /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/
  module_function

  def from_title(title)
    base = title.to_s.downcase.gsub(/[^a-z0-9]+/, '-').gsub(/\A-+|-+\z/, '')
    base = base[0, 64].sub(/-+\z/, '')
    base.empty? ? 'paper' : base
  end

  def available(base)
    slug = base
    suffix = 2
    while yield(slug)
      slug = "#{base}-#{suffix}"
      suffix += 1
    end
    slug
  end

  def for_citations(citations)
    used = {}
    citations.each do |citation|
      slug = citation['slug']
      next unless slug

      unless FORMAT.match?(slug) && !used.key?(slug)
        raise ArgumentError, "Invalid or duplicate paper slug: #{slug}"
      end
      used[slug] = true
    end

    citations.map do |citation|
      slug = citation['slug'] || available(from_title(citation['title'])) { |key| used.key?(key) }
      used[slug] = true
      slug
    end
  end
end
