# Generates one reading-note page per publication in _data/citations.yaml.
# Each page lives at /papers/<slug>/ and is rendered with _layouts/paper.html.
module Jekyll
  module PaperSlugs
    module_function

    def call(title)
      slug = title.to_s.downcase
      slug = slug.gsub(/[^a-z0-9]+/, "-").gsub(/\A-+|-+\z/, "")
      slug = slug[0, 64].sub(/-+\z/, "")
      slug.empty? ? "paper" : slug
    end
  end

  class PaperPage < Jekyll::PageWithoutAFile
    def initialize(site, citation)
      super(site, site.source, File.join("papers", citation["slug"]), "index.html")
      self.data = {
        "layout" => "paper",
        "title" => citation["title"],
        "description" => citation["description"],
        "citation" => citation,
        "permalink" => citation["url"],
      }
    end
  end

  class PaperGenerator < Jekyll::Generator
    safe true
    priority :low

    def generate(site)
      notes = site.data["paper-notes"] || {}
      citations = site.data["citations"]
      return unless citations.is_a?(Array)

      ccf = site.data["ccf"] || {}
      ranks = [
        ccf["a_publishers"] || [],
        ccf["b_publishers"] || [],
        ccf["c_publishers"] || [],
        ccf["expanded_publishers"] || [],
      ]

      used = {}
      citations.each_with_index do |citation, index|
        base = PaperSlugs.call(citation["title"])
        slug = base
        suffix = 2
        while used[slug]
          slug = "#{base}-#{suffix}"
          suffix += 1
        end
        used[slug] = true

        rank = ranks.index { |list| list.include?(citation["publisher"].to_s.strip) } || ranks.size
        citation["ccf_rank"] = rank
        begin
          stamp = Time.parse(citation["date"].to_s).to_i
        rescue StandardError
          stamp = 0
        end
        # ascending key: stronger CCF rank first, then newest first
        citation["sort_key"] = format("%d %010d %05d", rank, 9_999_999_999 - stamp, 99_999 - index)

        citation["slug"] = slug
        citation["url"] = "/papers/#{slug}/"
        citation["note"] = notes[slug] || {}
        site.pages << PaperPage.new(site, citation)
      end
    end
  end
end
