#!/usr/bin/env ruby
# Start the local authoring form with bundle exec ruby scripts/form.rb.
require 'webrick'
require 'json'
require 'base64'
require 'open3'
require 'securerandom'
require 'tmpdir'
require 'rbconfig'
require_relative 'authoring'

HTML = File.join(__dir__, 'form.html')
MAX_REQUEST_BYTES = 28 * 1024 * 1024
MAX_IMAGE_BYTES = 20 * 1024 * 1024

def request_body(req)
  too_large = '文件过大，请压缩图片后再上传。'
  raise SiteAuthoring::Error, too_large if req['content-length'].to_i > MAX_REQUEST_BYTES

  # Chunked uploads have no Content-Length. Bound the buffer while reading.
  payload = ''.b
  req.body do |chunk|
    raise SiteAuthoring::Error, too_large if payload.bytesize + chunk.bytesize > MAX_REQUEST_BYTES

    payload << chunk
  end
  body = JSON.parse(payload)
  raise SiteAuthoring::Error, '录入请求格式有误。' unless body.is_a?(Hash)

  body
end

def add_options(args, fields, body)
  fields.each do |key, flag|
    value = body[key]
    next if value.nil?
    unless value.is_a?(String) || (key == 'year' && value.is_a?(Integer))
      raise SiteAuthoring::Error, "#{key} 字段格式有误。"
    end
    value = value.to_s
    raise SiteAuthoring::Error, "#{key} 字段含有无效字符。" if value.include?("\0")

    value = value.strip
    args.concat(["--#{flag}", value]) unless value.empty?
  end
end

def save_upload(upload, folder)
  return nil if upload.nil?
  unless upload.is_a?(Hash) && upload['dataUrl'].to_s.match?(%r{\Adata:image/[a-z0-9.+-]+;base64,}i)
    raise SiteAuthoring::Error, '请上传有效的图片。'
  end

  path = File.join(folder, 'upload')
  bytes = Base64.strict_decode64(upload.fetch('dataUrl').split(',', 2).last)
  raise SiteAuthoring::Error, '图片超过 20 MB，请压缩后再上传。' if bytes.bytesize > MAX_IMAGE_BYTES

  File.binwrite(path, bytes)
  path
rescue ArgumentError
  raise SiteAuthoring::Error, '图片读取失败，请重新选择。'
end

def add_command(body, image)
  case body['kind']
  when 'paper'
    args = [RbConfig.ruby, 'scripts/add_paper.rb']
    fields = %w[title authors venue year link desc abstract mark status].to_h { |key| [key, key] }
    add_options(args, fields.merge('imageAsset' => 'image-asset'), body)
    notes = body['notes']
    if notes.is_a?(Hash)
      add_options(args, { 'bg' => 'background', 'ap' => 'approach', 're' => 'results', 'hi' => 'highlights' }, notes)
    end
  when 'member'
    args = [RbConfig.ruby, 'scripts/add_member.rb']
    add_options(args, { 'name' => 'name', 'nameCn' => 'name-cn', 'role' => 'role', 'year' => 'year',
                        'email' => 'email', 'homepage' => 'homepage' }, body)
    args.concat(%w[--status incoming]) if body['incoming'] == true
  else
    raise SiteAuthoring::Error, '请选择论文或成员。'
  end
  args.concat(['--image', image]) if image
  args
end

return unless $PROGRAM_NAME == __FILE__

server = nil
port = Integer(ENV.fetch('PORT', '4567'))
3.times do
  begin
    server = WEBrick::HTTPServer.new(Port: port, BindAddress: '127.0.0.1', AccessLog: [], Logger: WEBrick::Log.new(File::NULL))
    break
  rescue Errno::EADDRINUSE
    port += 1
  end
end
abort '端口被占用，试试 PORT=5000 bundle exec ruby scripts/form.rb' unless server

authority = "127.0.0.1:#{server.listeners.first.addr[1]}"
origin = "http://#{authority}"
token = SecureRandom.hex(32)

server.mount_proc('/') do |req, res|
  res['Cache-Control'] = 'no-store'
  if req.header['host'].first != authority
    res.status = 403
  elsif req.path != '/'
    res.status = 404
  elsif req.request_method != 'GET'
    res.status = 405
  else
    res['Content-Type'] = 'text/html; charset=utf-8'
    res.body = File.read(HTML, encoding: 'UTF-8').sub('__NEUIR_FORM_TOKEN__', token)
  end
end

server.mount_proc('/api/add') do |req, res|
  res['Content-Type'] = 'application/json; charset=utf-8'
  res['Cache-Control'] = 'no-store'
  if req.path != '/api/add' || req.request_method != 'POST'
    res.status = 405
    res.body = JSON.generate(ok: false, message: '请在录入页面提交。')
    next
  end
  if req.header['host'].first != authority || req.header['origin'].first != origin ||
     req.header['x-neuir-form-token'].first != token || req.content_type != 'application/json'
    res.status = 403
    res.body = JSON.generate(ok: false, message: '录入会话无效，请刷新本机页面。')
    next
  end

  begin
    body = request_body(req)

    Dir.mktmpdir('neuir-upload-') do |folder|
      args = add_command(body, save_upload(body['image'], folder))
      log, status = Open3.capture2e(*args, chdir: SiteAuthoring::ROOT)
      res.status = 422 unless status.success?
      res.body = JSON.generate(ok: status.success?, log: log)
    end
  rescue Errno::E2BIG
    res.status = 422
    res.body = JSON.generate(ok: false, message: '录入文字过长，请精简后重试。')
  rescue JSON::ParserError, SiteAuthoring::Error => e
    res.keep_alive = false
    res.status = 422
    res.body = JSON.generate(ok: false, message: e.message)
  end
end

url = "#{origin}/"
$stdout.sync = true
puts "录入界面已启动：#{url}"
puts '按 Ctrl+C 停止。'
Thread.new { sleep 1; system('open', url) }
%w[INT TERM].each { |signal| trap(signal) { server.shutdown } }
server.start
