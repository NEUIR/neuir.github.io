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

      used = {}
      citations.each do |citation|
        base = PaperSlugs.call(citation["title"])
        slug = base
        suffix = 2
        while used[slug]
          slug = "#{base}-#{suffix}"
          suffix += 1
        end
        used[slug] = true

        citation["slug"] = slug
        citation["url"] = "/papers/#{slug}/"
        citation["note"] = notes[slug] || {}
        site.pages << PaperPage.new(site, citation)
      end
    end
  end
end
