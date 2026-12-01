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
# 常用开关：--mark acl2026-main（供新闻页按标记拉取）、
#           --no-check（跳过构建校验）、--dry-run（只打印将要写入的内容）

require 'optparse'
require 'yaml'
require 'date'
require 'pathname'
require_relative 'authoring'
require_relative '../_plugins/paper_slugs'

CITATIONS = '_data/citations.yaml'
NOTES = '_data/paper-notes.yaml'
NOTE_FIELDS = %w[background approach results highlights].freeze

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

options = { check: true, dry_run: false }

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
  NOTE_FIELDS.each do |field|
    o.on("--#{field} TEXT") { |value| options[field] = value }
  end
  o.on('--status STATUS', %w[published accepted preprint report], 'published / accepted / preprint / report') { |v| options[:status] = v }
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

begin
  title = options.fetch(:title).strip
  authors = options.fetch(:authors).split(/[,，、]/).map(&:strip).reject(&:empty?)
  abort '请至少填写一位作者。' if authors.empty?
  venue_raw = options.fetch(:venue).strip
  venue = ALIASES.fetch(venue_raw.downcase, venue_raw)
  date_text = options[:date] || format('%04d-01-01', options[:year])
  unless date_text.match?(/\A\d{4}-\d{2}-\d{2}\z/)
    abort '请使用 YYYY-MM-DD 的日期。'
  end
  date = Date.iso8601(date_text)
  notes = options[:notes].to_s.split('|', 4)
  reading_note = NOTE_FIELDS.each_with_index.to_h do |field, index|
    [field, (options[field] || notes[index]).to_s.strip]
  end.reject { |_, value| value.empty? }

  paper_url = nil
  SiteAuthoring.edit(check: options[:check], dry_run: options[:dry_run]) do |stage|
    existing = YAML.safe_load(SiteAuthoring.read(CITATIONS))
    if existing.any? { |citation| citation.fetch('title').strip.casecmp?(title) }
      raise SiteAuthoring::Error, "这篇论文已经在论文列表中：#{title}"
    end

    existing_notes = YAML.safe_load(SiteAuthoring.read(NOTES))
    used_slugs = PaperSlugs.for_citations(existing)
    slug = PaperSlugs.available(PaperSlugs.from_title(title)) do |candidate|
      used_slugs.include?(candidate) || existing_notes.key?(candidate) ||
        File.exist?(File.join(SiteAuthoring::ROOT, 'images/projects', "#{candidate}.webp"))
    end

    image = if options[:image]
              "images/projects/#{slug}.webp"
            elsif options[:image_asset]
              path = Pathname.new(options[:image_asset].delete_prefix('/')).cleanpath.to_s
              metadata = JSON.parse(SiteAuthoring.read(SiteAuthoring::IMAGE_METADATA))
              unless path.start_with?('images/') && metadata.key?(path) && File.file?(File.join(SiteAuthoring::ROOT, path))
                raise SiteAuthoring::Error, '请选择仓库中已有且登记过尺寸的配图。'
              end
              path
            else
              raise SiteAuthoring::Error, '请用 --image 指定配图，或用 --image-asset 指定已有图片。'
            end

    entry = {
      'authors' => authors,
      'date' => date.iso8601,
      'image' => image,
      'link' => SiteAuthoring.web_url(options[:link], '论文地址'),
      'publisher' => venue,
      'title' => title,
      'slug' => slug,
    }
    status = options[:status] || ('accepted' if date > Date.today)
    entry['status'] = status if status
    { desc: 'description', abstract: 'abstract', mark: 'mark' }.each do |option, key|
      value = options[option].to_s.strip
      entry[key] = value unless value.empty?
    end

    puts YAML.dump([entry])
    puts YAML.dump(slug => reading_note) unless reading_note.empty?
    if options[:dry_run]
      puts '仅预览，未写入。'
      next
    end

    SiteAuthoring.add_image(stage, options[:image], 'projects', slug) if options[:image]
    SiteAuthoring.append_yaml(stage, CITATIONS, [entry])
    SiteAuthoring.append_yaml(stage, NOTES, slug => reading_note) unless reading_note.empty?
    paper_url = "/papers/#{slug}/"
  end
  puts "已写入。论文页地址：#{paper_url}" if paper_url
rescue SiteAuthoring::Error, Date::Error, Psych::SyntaxError => e
  abort e.message
end
