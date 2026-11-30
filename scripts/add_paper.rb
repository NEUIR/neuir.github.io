#!/usr/bin/env ruby
# 一条命令新增一篇论文：写 _data/citations.yaml、处理配图、补导读，然后跑校验。
#
# 示例：
#   ruby scripts/add_paper.rb \
#     --title "LegalDuet: Dual-View Contrastive Learning for Legal Judgment Prediction" \
#     --authors "Buqiang Xu, Xin Dai, Zhenghao Liu, Yu Gu, Ge Yu" \
#     --venue "ACM MM" --year 2026 \
#     --link "https://doi.org/10.1145/xxxxx" \
#     --image ~/Desktop/fig.png \
#     --desc "把法律判决预测拆成事实与法条两个视角做对比学习，缓解单一视角下的标签偏差。" \
#     --notes "判决预测依赖法条与事实的对应关系，但标注数据里两者常被混在一起建模。|用事实视图与法条视图分别编码，再做跨视图对比学习对齐。|在两个中文判决数据集上优于强基线，低资源类别提升明显。|双视角对齐的思路很轻，可直接接到现有判决预测模型上。"
#
# 常用开关：--featured（进首页亮点）、--mark acl2026-main（供新闻页按标记拉取）、
#           --no-check（跳过构建校验）、--dry-run（只打印将要写入的内容）

require 'optparse'
require 'yaml'
require 'json'
require 'date'

ROOT = File.expand_path('..', __dir__)
CITATIONS = File.join(ROOT, '_data/citations.yaml')
NOTES = File.join(ROOT, '_data/paper-notes.yaml')
CCF = File.join(ROOT, '_data/ccf.yaml')

ALIASES = {
  'acl' => 'Proceedings of ACL',
  'acl findings' => 'Proceedings of ACL (Findings)',
  'acl(findings)' => 'Proceedings of ACL (Findings)',
  'emnlp' => 'Proceedings of EMNLP',
  'emnlp findings' => 'Proceedings of EMNLP (Findings)',
  'kdd' => 'Proceedings of KDD',
  'kdd d&b' => 'Proceedings of KDD (Datasets and Benchmarks Track)',
  'sigir' => 'Proceedings of SIGIR',
  'www' => 'Proceedings of WWW',
  'neurips' => 'Proceedings of NeurIPS',
  'nips' => 'Proceedings of NeurIPS',
  'icml' => 'Proceedings of ICML',
  'iclr' => 'Proceedings of ICLR',
  'aaai' => 'Proceedings of AAAI',
  'ijcai' => 'Proceedings of IJCAI',
  'mm' => 'Proceedings of ACM MM',
  'acm mm' => 'Proceedings of ACM MM',
  'icde' => 'Proceedings of ICDE',
  'cikm' => 'Proceedings of CIKM',
  'naacl' => 'Proceedings of NAACL',
  'naacl findings' => 'Proceedings of NAACL (Findings)',
  'coling' => 'Proceedings of COLING',
  'lrec-coling' => 'Proceedings of LREC-COLING',
  'icassp' => 'Proceedings of ICASSP',
  'dasfaa' => 'Proceedings of DASFAA',
  'ecml-pkdd' => 'Proceedings of ECML-PKDD',
  'tois' => 'Journal of ACM Transactions on Information Systems (TOIS)',
  'tkde' => 'Journal of IEEE Transactions on Knowledge and Data Engineering (TKDE)',
  'jcst' => 'Journal of Computer Science and Technology (JCST)'
}.freeze

options = {
  authors: [], check: true, dry_run: false, featured: false
}

parser = OptionParser.new do |o|
  o.banner = '用法: ruby scripts/add_paper.rb --title "..." --authors "A, B, C" --venue ACL --year 2026 --link URL [选项]'
  o.on('--title TITLE', '论文标题（必填）') { |v| options[:title] = v }
  o.on('--authors LIST', '作者，英文逗号或顿号分隔（必填）') { |v| options[:authors] = v }
  o.on('--venue VENUE', '会议/期刊，可写简写：ACL / EMNLP / KDD / SIGIR / TOIS ...') { |v| options[:venue] = v }
  o.on('--year YEAR', Integer, '发表年份，生成 date 用（默认 1 月 1 日）') { |v| options[:year] = v }
  o.on('--date DATE', '精确日期 YYYY-MM-DD，覆盖 --year') { |v| options[:date] = v }
  o.on('--link URL', '论文链接（DOI / ACL Anthology / arXiv）') { |v| options[:link] = v }
  o.on('--image PATH', '配图文件（png/jpg/webp），会自动转 webp 并生成缩略图') { |v| options[:image] = v }
  o.on('--image-asset PATH', '直接复用仓库里已有的图，如 images/projects/xxx.webp') { |v| options[:image_asset] = v }
  o.on('--desc TEXT', '一句话中文看点，显示在卡片上') { |v| options[:desc] = v }
  o.on('--abstract TEXT', '英文摘要（可选）') { |v| options[:abstract] = v }
  o.on('--notes "背景|做法|结果|亮点"', '生成导读页内容，四段用半角竖线分隔') { |v| options[:notes] = v }
  o.on('--mark MARK', '标记，如 acl2026-main，供新闻页按标记拉取论文') { |v| options[:mark] = v }
  o.on('--featured', '同时放进首页「亮点工作」') { options[:featured] = true }
  o.on('--no-check', '写完不跑构建校验') { options[:check] = false }
  o.on('--dry-run', '只打印要写入的内容，不落盘') { options[:dry_run] = true }
  o.on('-h', '--help', '显示帮助') { puts o; exit }
end

begin
  parser.parse!(ARGV)
rescue OptionParser::ParseError => e
  abort "参数有误：#{e.message}\n\n#{parser}"
end

missing = %i[title authors venue link].reject { |key| options[key].to_s.strip != '' }
missing << :year unless options[:year] || options[:date]
abort "缺少必填项：#{missing.join(', ')}\n\n#{parser}" unless missing.empty?

def slug_for(title)
  slug = title.to_s.downcase.gsub(/[^a-z0-9]+/, '-').gsub(/\A-+|-+\z/, '')
  slug = slug[0, 64].sub(/-+\z/, '')
  slug.empty? ? 'paper' : slug
end

def yaml_string(value)
  "'#{value.to_s.strip.gsub("'", "''")}'"
end

title = options[:title].strip
authors = options[:authors].split(/[,，、]/).map(&:strip).reject(&:empty?)
venue_raw = options[:venue].strip
venue = ALIASES[venue_raw.downcase] || venue_raw
slug = slug_for(title)
date = options[:date] || format('%04d-01-01', options[:year])

existing = YAML.load_file(CITATIONS)
if existing.any? { |c| c['title'].to_s.strip.downcase == title.downcase }
  abort "这篇论文已经在 _data/citations.yaml 里了：#{title}"
end

ccf = YAML.load_file(CCF)
known = %w[a_publishers b_publishers c_publishers expanded_publishers].flat_map { |k| Array(ccf[k]) }
puts "会议/期刊：#{venue}#{known.include?(venue) ? '' : '（未在 _data/ccf.yaml 中，CCF 标记会按未收录处理；需要的话请先补进 ccf.yaml）'}"

image_path =
  if options[:image]
    target = "images/projects/#{slug}.webp"
    unless options[:dry_run]
      ok = system('node', File.join(ROOT, 'scripts/add_image.cjs'), File.expand_path(options[:image]), 'projects', slug, chdir: ROOT)
      abort '配图处理失败，未写入任何内容。' unless ok
    end
    target
  elsif options[:image_asset]
    options[:image_asset].sub(%r{\A/}, '')
  else
    abort '请用 --image 指定配图，或用 --image-asset 指定仓库里已有的图片。'
  end

lines = []
lines << "# #{venue}"
lines << '- authors:'
authors.each { |name| lines << "  - #{name}" }
lines << "  date: '#{date}'"
lines << "  image: #{image_path}"
lines << "  link: #{yaml_string(options[:link])}"
lines << "  publisher: #{yaml_string(venue)}"
lines << "  title: #{yaml_string(title)}"
lines << "  mark: #{options[:mark]}" if options[:mark]
lines << '  featured: true' if options[:featured]
if options[:desc]
  lines << '  description: >-'
  lines << "    #{options[:desc].strip}"
end
if options[:abstract]
  lines << '  abstract: >-'
  lines << "    #{options[:abstract].strip}"
end
block = lines.join("\n") + "\n"

note_block = ''
if options[:notes]
  parts = options[:notes].split('|', 4).map(&:strip)
  parts.fill('', parts.length...4)
  fields = %w[background approach results highlights]
  note_block = "#{slug}:\n" + fields.each_with_index.map { |field, index|
    "  #{field}: \"#{parts[index].gsub('"', '\\"')}\""
  }.join("\n") + "\n"
end

puts
puts "标题：#{title}"
puts "作者：#{authors.join('、')}"
puts "日期：#{date}   图片：#{image_path}   导读：#{options[:notes] ? '已填' : '未填（论文页会少一段中文导读）'}"
puts
puts '--- _data/citations.yaml 追加 ---'
puts block
puts '--- _data/paper-notes.yaml 追加 ---'
puts(note_block.empty? ? "（无）\n" : note_block)

if options[:dry_run]
  puts '（dry-run，未写入）'
  exit 0
end

File.open(CITATIONS, 'a') { |file| file.write("\n#{block}") } unless block.empty?
unless note_block.empty?
  File.open(NOTES, 'a') { |file| file.write("\n#{note_block}") }
end

puts
puts "已写入。论文页地址：/papers/#{slug}/"
puts '如果这是新会议，记得检查 _data/ccf.yaml 里有没有这个 publisher，否则 CCF 角标会缺失。'
puts '若开启了 --featured，首页亮点会自动出现这张卡片（校验要求两者一一对应）。'

if options[:check]
  puts
  puts '开始构建 + 校验 ...'
  ok = system('bash', File.join(ROOT, 'scripts/validate.sh'), chdir: ROOT)
  if ok
    puts '校验通过。确认无误后：scripts/publish.sh "新增论文：' + title[0, 30] + '"'
  else
    warn '校验未通过，先按上面的报错修好再发布。'
    exit 1
  end
end
