#!/usr/bin/env ruby
# 一条命令新增一位成员：建 _members/<slug>.md、处理头像、登记进组顺序，然后跑校验。
#
# 示例：
#   ruby scripts/add_member.rb \
#     --name "Bo Sun" --name-cn 孙博 --role ms --year 2025 \
#     --email bo@example.com --image ~/Desktop/bo.jpg
#
# 常用开关：--status incoming（研0/待入学）、--homepage 个人主页、
#           --no-check（跳过构建校验）、--dry-run（只打印）
#
# role：co（联合培养）、phd（博士）、ms（硕士）

require 'optparse'
require 'yaml'

ROOT = File.expand_path('..', __dir__)
MEMBERS = File.join(ROOT, '_members')
TEAM = File.join(ROOT, '_data/team.yaml')

ROLES = { 'co' => 'co', 'phd' => 'phd', 'ms' => 'ms' }.freeze

options = { check: true, dry_run: false }

parser = OptionParser.new do |o|
  o.banner = '用法: ruby scripts/add_member.rb --name "Bo Sun" --name-cn 孙博 --role ms --year 2025 --image 头像 --email 邮箱'
  o.on('--name NAME', '英文姓名，决定文件名与排序（必填）') { |v| options[:name] = v }
  o.on('--name-cn NAME', '中文姓名（必填）') { |v| options[:name_cn] = v }
  o.on('--role ROLE', 'co / phd / ms（必填）') { |v| options[:role] = v }
  o.on('--year YEAR', Integer, '入学年份（必填）') { |v| options[:year] = v }
  o.on('--email MAIL', '邮箱，显示在详情页') { |v| options[:email] = v }
  o.on('--image PATH', '头像文件，会裁成 479×479 方图') { |v| options[:image] = v }
  o.on('--status STATUS', 'incoming 表示研0/未入学') { |v| options[:status] = v }
  o.on('--homepage URL', '个人主页，卡片点击跳转') { |v| options[:link] = v }
  o.on('--no-check', '写完不跑构建校验') { options[:check] = false }
  o.on('--dry-run', '只打印要写入的内容，不落盘') { options[:dry_run] = true }
  o.on('-h', '--help', '显示帮助') { puts o; exit }
end

begin
  parser.parse!(ARGV)
rescue OptionParser::ParseError => e
  abort "参数有误：#{e.message}\n\n#{parser}"
end

missing = %i[name name_cn role year].reject { |key| options[key].to_s.strip != '' }
abort "缺少必填项：#{missing.join(', ')}\n\n#{parser}" unless missing.empty?
role = ROLES[options[:role].to_s.downcase]
abort "--role 只能是 co / phd / ms" unless role

def slug_for(name)
  slug = name.to_s.downcase.gsub(/[^a-z0-9]+/, '-').gsub(/\A-+|-+\z/, '')
  slug.empty? ? 'member' : slug
end

slug = slug_for(options[:name])
path = File.join(MEMBERS, "#{slug}.md")
abort "已经有这个文件了：_members/#{slug}.md" if File.exist?(path)

profiles = Dir[File.join(MEMBERS, '*.md')].map { |file| YAML.load_file(file) }
if profiles.any? { |profile| profile['name_cn'].to_s.strip == options[:name_cn].strip }
  abort "团队里已经有 #{options[:name_cn]} 了（按中文姓名查重）。"
end
if profiles.any? { |profile| profile['name'].to_s.strip.downcase == options[:name].strip.downcase }
  abort "团队里已经有英文名 #{options[:name]} 了。"
end

image_path = "images/headshots/#{slug}.webp"
if options[:image] && !options[:dry_run]
  ok = system('node', File.join(ROOT, 'scripts/add_image.cjs'), File.expand_path(options[:image]), 'headshots', slug, chdir: ROOT)
  abort '头像处理失败，未写入任何内容。' unless ok
elsif options[:image].nil?
  abort '请用 --image 指定头像（团队页需要方图，脚本会自动裁切）。'
end

front = [
  '---',
  "name: #{options[:name].strip}",
  "name_cn: #{options[:name_cn].strip}",
  "image: #{image_path}",
  "role: #{role}",
  "joined_year: #{options[:year]}"
]
front << "status: #{options[:status]}" if options[:status]
front << "affiliation: #{options[:email].strip}" if options[:email]
front << "link: #{options[:link].strip}" if options[:link]
front << '---'
front << ''
front << "This is #{options[:name].strip}'s Personal Page."
front << ''
content = front.join("\n")

team = YAML.load_file(TEAM)
join_order = Array(team['join_order']).map(&:to_s)
already_ordered = join_order.include?(options[:name_cn].strip)

puts "姓名：#{options[:name_cn]}（#{options[:name]}）  角色：#{role}  入学：#{options[:year]}#{options[:status] ? "  状态：#{options[:status]}" : ''}"
puts "头像：#{image_path}"
puts "进组顺序：#{already_ordered ? '已在 _data/team.yaml 中' : '将追加到 join_order 末尾（要插到别人前面请手动调整 _data/team.yaml）'}"
puts
puts '--- 新文件 _members/' + slug + '.md ---'
puts content

if options[:dry_run]
  puts '（dry-run，未写入）'
  exit 0
end

File.write(path, content)

unless already_ordered
  raw = File.read(TEAM)
  if raw =~ /^join_order:\s*$/
    # 追加到 join_order 列表末尾：找到最后一个 "  - " 行后插入
    lines = raw.lines
    start = lines.index { |line| line.start_with?('join_order:') }
    last_item = start
    ((start + 1)...lines.length).each do |index|
      break unless lines[index].start_with?('  - ')
      last_item = index
    end
    lines.insert(last_item + 1, "  - #{options[:name_cn].strip}\n")
    File.write(TEAM, lines.join)
  else
    warn "警告：_data/team.yaml 里没有 join_order，排序会按年份与姓名自动决定。"
  end
end

puts
puts '已写入。团队成员页人数会自动 +1，不需要改文案。'
puts '新闻里如果要提这位新同学，记得在 _posts/ 写一条。'

if options[:check]
  puts
  puts '开始构建 + 校验 ...'
  ok = system('bash', File.join(ROOT, 'scripts/validate.sh'), chdir: ROOT)
  if ok
    puts '校验通过。确认无误后：scripts/publish.sh "新增成员：' + options[:name_cn] + '"'
  else
    warn '校验未通过，先按上面的报错修好再发布。'
    exit 1
  end
end
