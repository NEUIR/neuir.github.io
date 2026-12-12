require 'fileutils'
require 'bundler'
require 'json'
require 'open3'
require 'tempfile'
require 'tmpdir'
require 'uri'
require 'yaml'

module SiteAuthoring
  ROOT = File.expand_path('..', __dir__)
  IMAGE_METADATA = '_data/image_metadata.json'

  class Error < StandardError; end

  module_function

  def with_lock
    directory = File.join(ROOT, '.jekyll-cache')
    FileUtils.mkdir_p(directory)
    File.open(File.join(directory, 'authoring.lock'), File::RDWR | File::CREAT, 0o600) do |lock|
      lock.flock(File::LOCK_EX)
      yield
    end
  end

  def edit(check:, dry_run:)
    with_lock do
      Dir.mktmpdir('neuir-edit-') do |stage|
        yield stage
        next if dry_run

        apply(stage) do
          if check && !Bundler.with_unbundled_env { system('bash', 'scripts/validate.sh', chdir: ROOT) }
            raise Error, '站点校验失败，已撤销本次写入。'
          end
        end
      end
    end
  end

  def apply(stage)
    originals = {}
    done = false
    Dir.glob('**/*', base: stage).sort.each do |path|
      staged = File.join(stage, path)
      next unless File.file?(staged)

      target = File.join(ROOT, path)
      original = File.exist?(target) ? File.binread(target) : nil
      replace(target, File.binread(staged))
      originals[path] = original
    end
    yield
    done = true
  ensure
    # Editors do not take the authoring lock. A rollback must not overwrite
    # their changes or remove images that the edited records may still use.
    conflicts = originals.keys.reject do |path|
      target = File.join(ROOT, path)
      File.file?(target) && FileUtils.compare_file(target, File.join(stage, path))
    end
    unless conflicts.empty?
      raise Error, "录入期间其他程序修改了 #{conflicts.join('、')}。已保留当前文件，请核对后重新校验。"
    end
    unless done
      originals.each do |path, content|
        target = File.join(ROOT, path)
        content.nil? ? FileUtils.rm_f(target) : replace(target, content)
      end
    end
  end

  def replace(target, content)
    directory = File.dirname(target)
    FileUtils.mkdir_p(directory)
    Tempfile.create(['.authoring-', '.tmp'], directory, binmode: true) do |file|
      file.write(content)
      file.close
      File.chmod(File.exist?(target) ? File.stat(target).mode & 0o777 : 0o644, file.path)
      File.rename(file.path, target)
    end
  end

  def read(path)
    File.read(File.join(ROOT, path))
  end

  def stage_write(stage, path, content)
    target = File.join(stage, path)
    FileUtils.mkdir_p(File.dirname(target))
    File.write(target, content)
  end

  def append_yaml(stage, path, entry)
    content = read(path).rstrip + "\n\n" + YAML.dump(entry).delete_prefix("---\n")
    YAML.safe_load(content)
    stage_write(stage, path, content)
  end

  def add_image(stage, source, folder, slug, wide: false)
    args = [File.expand_path(source), folder, slug, stage]
    args << '--wide' if wide
    output, status = Open3.capture2e('node', File.join(ROOT, 'scripts/add_image.cjs'), *args, chdir: ROOT)
    raise Error, "图片处理失败：#{output.strip}" unless status.success?

    metadata = JSON.parse(read(IMAGE_METADATA))
    metadata.merge!(JSON.parse(output))
    stage_write(stage, IMAGE_METADATA, JSON.pretty_generate(metadata.sort.to_h) + "\n")
  end

  def web_url(value, label)
    value = value.to_s.strip
    uri = URI.parse(value)
    return value if %w[http https].include?(uri.scheme) && uri.host && !uri.userinfo && uri.port.between?(1, 65_535)

    raise Error, "#{label}须为有效的 HTTP(S) 网址。"
  rescue URI::InvalidURIError
    raise Error, "#{label}须为有效的 HTTP(S) 网址。"
  end
end
