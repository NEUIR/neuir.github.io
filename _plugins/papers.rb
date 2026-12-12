# Generates one reading-note page per publication in _data/citations.yaml.
# Each page lives at /papers/<slug>/ and is rendered with _layouts/paper.html.
require_relative "paper_slugs"

module Jekyll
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

    CCF_LEVELS = %w[A B C Expanded].freeze
    STATUS_LABELS = {
      "published" => "已发表", "accepted" => "已录用", "preprint" => "预印本", "report" => "技术报告"
    }.freeze

    def generate(site)
      notes = site.data["paper-notes"] || {}
      citations = site.data["citations"]
      return unless citations.is_a?(Array)

      ccf = site.data["ccf"] || {}
      ranks = CCF_LEVELS.map { |level| ccf["#{level.downcase}_publishers"] || [] }

      stats = { "total" => citations.size, "published" => 0, "ccf_a" => 0, "journal" => 0, "year_from" => nil }

      slugs = PaperSlugs.for_citations(citations)
      citations.each_with_index do |citation, index|
        slug = slugs.fetch(index)

        publisher = citation["publisher"].to_s.strip
        journal = publisher.start_with?("Journal")
        # Findings inherits the main conference's rank on every page and in totals.
        conference = publisher.delete_suffix(" (Findings)")
        rank = ranks.index { |list| list.include?(conference) } ||
               ranks.index { |list| list.include?(publisher) } || ranks.size
        citation["ccf_rank"] = rank
        citation["ccf_level"] = CCF_LEVELS[rank]
        status = citation.fetch("status", "published")
        label = STATUS_LABELS.fetch(status)
        citation["status_label"] = status == "published" ? nil : label
        category = journal ? "期刊 期刊论文 journal" : "会议 会议论文 conference"
        citation["search_category"] = case status
                                      when "preprint" then "#{label} preprint"
                                      when "report" then "#{label} technical report"
                                      else "#{category} #{label} #{status}"
                                      end
        published_at = begin
          Time.parse(citation["date"].to_s)
        rescue ArgumentError
          nil
        end
        # ascending key: stronger CCF rank first, then newest first
        citation["sort_key"] = format("%d %010d %05d", rank, 9_999_999_999 - published_at.to_i, 99_999 - index)

        if status == "published"
          stats["published"] += 1
          stats["ccf_a"] += 1 if rank.zero?
          stats["journal"] += 1 if journal
          year = published_at&.year
          stats["year_from"] = year if year && (!stats["year_from"] || year < stats["year_from"])
        end

        citation["slug"] = slug
        citation["url"] = "/papers/#{slug}/"
        citation["note"] = notes[slug] || {}
        site.pages << PaperPage.new(site, citation)
      end

      site.data["paper_stats"] = stats
    end
  end
end
