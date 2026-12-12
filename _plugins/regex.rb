require 'liquid'

module Jekyll
  module RegexFilters
    def regex_scan(string, search, multi = false)
      regex = multi ? /#{search}/m : /#{search}/
      string[regex, 1]
    end

    def regex_replace(string, search, replace)
      string.gsub(/#{search}/m, replace)
    end
  end
end

Liquid::Template.register_filter(Jekyll::RegexFilters)
