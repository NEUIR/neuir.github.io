require 'liquid'

module Jekyll
  module ArrayFilters
    # filter out empty and trim entries in array
    def array_filter(array)
      return array
        .map{|x| x.is_a?(String) ? x.strip() : x}
        .select{|x| x and x != ""}
    end
  end
end

Liquid::Template.register_filter(Jekyll::ArrayFilters)
