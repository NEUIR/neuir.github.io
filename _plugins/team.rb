require 'liquid'

module Jekyll
  module TeamFilters
    # Keep cohort years separate from the explicit, named joining order.
    def sort_team(members, team)
      faculty = team.fetch('faculty_order', [])
      joining = team.fetch('join_order', [])
      positions = joining.each_with_index.to_h.merge(faculty.each_with_index.to_h)

      members.sort_by do |member|
        incoming = member['status'] == 'incoming' ? 1 : 0
        year = member['enrollment_year'] || member['joined_year'] || 0
        name = member['name_cn'] || member['name']
        [incoming, year, positions.fetch(name, positions.length), name]
      end
    end
  end
end

Liquid::Template.register_filter(Jekyll::TeamFilters)

# Head counts shown on the team page are derived from the member collection and
# the alumni list, so adding or removing a member updates the numbers.
Jekyll::Hooks.register :site, :post_read do |site|
  members = site.collections.fetch('members').docs
  current = lambda do |role|
    members.count { |member| member.data['role'] == role && member.data['status'] != 'alumni' }
  end

  site.data['team_stats'] = {
    'phd' => current.call('phd'),
    'ms' => current.call('ms'),
    'co' => current.call('co'),
    'alumni' => Array(site.data['alumni']).length
  }
end
