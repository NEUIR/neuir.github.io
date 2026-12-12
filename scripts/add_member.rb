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
# role：co（合作导师）、joint（联合培养研究生）、phd（博士）、ms（硕士）

require 'optparse'
require 'yaml'
require_relative 'authoring'

TEAM = '_data/team.yaml'
ROLES = %w[co joint phd ms].freeze

options = { check: true, dry_run: false }

parser = OptionParser.new do |o|
  o.banner = '用法: ruby scripts/add_member.rb --name "Bo Sun" --name-cn 孙博 --role ms --year 2025 --image 头像 --email 邮箱'
  o.on('--name NAME', '英文姓名，决定文件名与排序（必填）') { |v| options[:name] = v }
  o.on('--name-cn NAME', '中文姓名（必填）') { |v| options[:name_cn] = v }
  o.on('--role ROLE', 'co / joint / phd / ms（必填）') { |v| options[:role] = v }
  o.on('--year YEAR', '入学年份（必填）') { |v| options[:year] = v }
  o.on('--email MAIL', '成员联系邮箱') { |v| options[:email] = v }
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
role = options.fetch(:role).downcase
abort "身份必须是 #{ROLES.join(' / ')}。" unless ROLES.include?(role)
abort '请使用四位数的入学或进组年份。' unless options[:year].match?(/\A[1-9]\d{3}\z/)
email = options[:email].to_s.strip
abort '请填写有效的联系邮箱。' unless email.empty? || URI::MailTo::EMAIL_REGEXP.match?(email)
abort '请用 --image 指定头像。' if options[:image].to_s.strip.empty?

name = options.fetch(:name).strip
name_cn = options.fetch(:name_cn).strip
slug = name.downcase.gsub(/[^a-z0-9]+/, '-').gsub(/\A-+|-+\z/, '')
abort '英文姓名须包含字母或数字。' if slug.empty?

begin
  SiteAuthoring.edit(check: options[:check], dry_run: options[:dry_run]) do |stage|
    path = "_members/#{slug}.md"
    image = "images/headshots/#{slug}.webp"
    existing = Dir.glob(File.join(SiteAuthoring::ROOT, '_members/*.md')).map { |file| YAML.safe_load_file(file) }
    if File.exist?(File.join(SiteAuthoring::ROOT, path)) || File.exist?(File.join(SiteAuthoring::ROOT, image)) ||
       existing.any? { |profile| profile['name_cn'] == name_cn || profile['name'].to_s.casecmp?(name) }
      raise SiteAuthoring::Error, '该姓名或头像文件名已经存在。'
    end

    profile = {
      'name' => name,
      'name_cn' => name_cn,
      'image' => image,
      'role' => role,
      'joined_year' => options[:year].to_i,
    }
    profile['status'] = options[:status].strip if options[:status]
    profile['affiliation'] = email unless email.empty?
    profile['link'] = SiteAuthoring.web_url(options[:link], '个人主页') if options[:link]

    content = YAML.dump(profile) + "---\n"
    puts content
    if options[:dry_run]
      puts '仅预览，未写入。'
      next
    end

    raw_team = SiteAuthoring.read(TEAM)
    order = YAML.safe_load(raw_team).fetch('join_order')
    unless order.include?(name_cn)
      items = YAML.dump([name_cn]).delete_prefix("---\n").lines.map { |line| "  #{line}" }.join
      updated_team = raw_team.sub(/^join_order:[ \t]*\r?\n(?:  - .*\n)*/) { |list| list + items }
      unless YAML.safe_load(updated_team).fetch('join_order') == order + [name_cn]
        raise SiteAuthoring::Error, '无法更新成员排序，请检查 _data/team.yaml 中的 join_order。'
      end
      SiteAuthoring.stage_write(stage, TEAM, updated_team)
    end

    SiteAuthoring.add_image(stage, options[:image], 'headshots', slug)
    SiteAuthoring.stage_write(stage, path, content)
  end
  puts "已写入成员：#{name_cn}" unless options[:dry_run]
rescue SiteAuthoring::Error, Psych::SyntaxError => e
  abort e.message
end
