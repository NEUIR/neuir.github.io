require 'liquid'

module Jekyll
  module MiscFilters
    # fallback if value unspecified
    def is_nil(value, fallback)
      value.nil? ? fallback : value
    end

    def object_items(object)
      object.is_a?(Hash) ? object.keys : object
    end

    # filter a list of hashes by comma-sep'd field:value pairs
    def data_filter(data, filters)
      if not data.is_a?(Array) or not filters.is_a?(String)
        return data
      end
      data = data.clone
      for filter in array_filter(filters.split(","))
        key, value = array_filter(filter.split(":"))
        # find unspecified fields
        if value == nil
          data.select!{|d| d[key] == nil}
        # find fields that match regex
        elsif value.is_a?(String)
          data.select!{|d| d[key].to_s =~ /#{value}/m}
        end
      end
      return data
    end
  end
end

Liquid::Template.register_filter(Jekyll::MiscFilters)
