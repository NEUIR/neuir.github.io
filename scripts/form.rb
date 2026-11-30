#!/usr/bin/env ruby
# 本机可视化录入界面：浏览器里填表，提交后自动调用 add_paper.rb / add_member.rb。
#   ruby scripts/form.rb            # 默认 http://127.0.0.1:4567
#   PORT=5000 ruby scripts/form.rb
# 或双击 scripts/新内容.command。

require 'webrick'
require 'json'
require 'base64'
require 'open3'
require 'fileutils'
require 'securerandom'
require 'tmpdir'

ROOT = File.expand_path('..', __dir__)
TMP = File.join(Dir.tmpdir, 'neuir-form')
FileUtils.mkdir_p(TMP)
HTML = File.join(__dir__, 'form.html')

def run_cmd(args)
  out, status = Open3.capture2e(*args, chdir: ROOT)
  [status.success?, out]
end

def save_upload(upload)
  return nil unless upload.is_a?(Hash) && upload['dataUrl'].to_s.include?(',')
  meta, payload = upload['dataUrl'].split(',', 2)
  ext = (meta[/image\/([a-z0-9]+)/, 1] || 'png').downcase
  ext = 'jpg' if %w[jpeg jpg].include?(ext)
  name = upload['name'].to_s.gsub(/[^\w.\-]/, '')
  name = 'upload' if name.empty?
  path = File.join(TMP, "#{SecureRandom.hex(6)}-#{name}.#{ext}")
  File.binwrite(path, Base64.decode64(payload))
  path
end

def build_paper(body)
  errors = []
  %w[title authors venue link].each { |key| errors << key if body[key].to_s.strip.empty? }
  errors << 'year' if body['year'].to_s.strip.empty?
  image = save_upload(body['image'])
  asset = body['imageAsset'].to_s.strip
  errors << 'image' if image.nil? && asset.empty?
  return [nil, errors] unless errors.empty?

  args = ['ruby', 'scripts/add_paper.rb',
          '--title', body['title'].to_s.strip,
          '--authors', body['authors'].to_s.strip,
          '--venue', body['venue'].to_s.strip,
          '--year', body['year'].to_s.strip,
          '--link', body['link'].to_s.strip]
  if image
    args += ['--image', image]
  else
    args += ['--image-asset', asset]
  end
  args += ['--desc', body['desc'].to_s.strip] unless body['desc'].to_s.strip.empty?
  args += ['--abstract', body['abstract'].to_s.strip] unless body['abstract'].to_s.strip.empty?
  args += ['--mark', body['mark'].to_s.strip] unless body['mark'].to_s.strip.empty?
  notes = body['notes'].is_a?(Hash) ? body['notes'] : {}
  parts = %w[bg ap re hi].map { |key| notes[key].to_s.strip }
  unless parts.all?(&:empty?)
    args += ['--notes', parts.join('|')]
  end
  args << '--featured' if body['featured'] == true
  [args, errors]
end

def build_member(body)
  errors = []
  %w[name nameCn role].each { |key| errors << key if body[key].to_s.strip.empty? }
  errors << 'year' if body['year'].to_s.strip.empty?
  image = save_upload(body['image'])
  errors << 'image' if image.nil?
  return [nil, errors] unless errors.empty?

  args = ['ruby', 'scripts/add_member.rb',
          '--name', body['name'].to_s.strip,
          '--name-cn', body['nameCn'].to_s.strip,
          '--role', body['role'].to_s.strip,
          '--year', body['year'].to_s.strip,
          '--image', image]
  args += ['--email', body['email'].to_s.strip] unless body['email'].to_s.strip.empty?
  args += ['--homepage', body['homepage'].to_s.strip] unless body['homepage'].to_s.strip.empty?
  args += ['--status', 'incoming'] if body['incoming'] == true
  [args, errors]
end

server = nil
port = (ENV['PORT'] || 4567).to_i
3.times do
  begin
    server = WEBrick::HTTPServer.new(Port: port, BindAddress: '127.0.0.1', AccessLog: [], Logger: WEBrick::Log.new(File::NULL))
    break
  rescue Errno::EADDRINUSE
    port += 1
  end
end
abort '端口被占用，试试 PORT=5000 ruby scripts/form.rb' unless server

server.mount_proc('/') do |req, res|
  res['Content-Type'] = 'text/html; charset=utf-8'
  res.body = File.read(HTML, encoding: 'UTF-8')
end

server.mount_proc('/api/add') do |req, res|
  res['Content-Type'] = 'application/json; charset=utf-8'
  begin
    body = JSON.parse(req.body.to_s)
    args, errors = body['kind'] == 'member' ? build_member(body) : build_paper(body)
    if args.nil?
      res.body = JSON.generate(ok: false, stage: 'input', message: "还有必填项没填：#{errors.join('、')}")
      next
    end
    ok, log = run_cmd(args)
    res.body = JSON.generate(ok: ok, stage: 'write', log: log, command: args.map { |a| a.include?(' ') ? "'#{a}'" : a }.join(' '))
  rescue StandardError => e
    res.body = JSON.generate(ok: false, stage: 'crash', message: e.message)
  end
end

server.mount_proc('/api/validate') do |req, res|
  res['Content-Type'] = 'application/json; charset=utf-8'
  ok, log = run_cmd(['bash', 'scripts/validate.sh'])
  res.body = JSON.generate(ok: ok, log: log)
end

server.mount_proc('/api/publish') do |req, res|
  res['Content-Type'] = 'application/json; charset=utf-8'
  body = (JSON.parse(req.body.to_s) rescue {})
  message = body['message'].to_s.strip
  message = '更新站内内容' if message.empty?
  ok, log = run_cmd(['bash', 'scripts/publish.sh', message])
  res.body = JSON.generate(ok: ok, log: log)
end

url = "http://127.0.0.1:#{port}/"
puts "录入界面已启动：#{url}"
puts '关掉这个终端窗口即可停止。'
Thread.new { sleep 1; system('open', url) }
trap('INT') { server.shutdown }
server.start
