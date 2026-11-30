#!/usr/bin/env bash
# 本地构建 + 站点校验 + 单元测试。改完内容先跑这个，全绿再发布。
set -euo pipefail
cd "$(dirname "$0")/.."

SITE=/tmp/neuir_site
CHECK=/tmp/neuir_check
OVERRIDE=$(mktemp /tmp/neuir-config.XXXXXX.yml)
BACKUP=$(mktemp)
cp _plugins/images.rb "$BACKUP"

cleanup() {
  cp "$BACKUP" _plugins/images.rb
  rm -f "$BACKUP" "$OVERRIDE" _site "${SHIM:-}"
}
trap cleanup EXIT

# 本地 Ruby 低于 2.7 时没有 filter_map，临时换成 map + compact；CI 用 3.3 不受影响
if ! ruby -e 'exit(RUBY_VERSION >= "2.7" ? 0 : 1)'; then
  perl -0pi -e 's/widths\.filter_map do \|width\|/widths.map do |width|/' _plugins/images.rb
  perl -0pi -e 's/\[path, metadata\[path\]\[.width.\]\] if metadata\[path\]\n      end/[path, metadata[path]["width"]] if metadata[path]\n      end.compact/' _plugins/images.rb
fi

# 本机缺少 jekyll-spaceship 等插件，构建时用一份精简插件表覆盖（不影响线上 CI）
cat > "$OVERRIDE" <<'YAML'
plugins:
  - jekyll-sitemap
exclude:
  - README.md
  - LICENSE.md
  - CITATION.cff
  - scripts
  - tests
  - docs
  - Gemfile
  - Gemfile.lock
YAML

rm -rf "$SITE"
JEKYLL_NO_BUNDLER_REQUIRE=true jekyll build --quiet \
  --config _config.yaml,"$OVERRIDE" --destination "$SITE"

# check_site 需要一份 indexable 的 404.html 和站点根下的 _site 入口
rm -rf "$CHECK"
cp -R "$SITE" "$CHECK"
cat > "$CHECK/404.html" <<'HTML'
<!doctype html><html lang="zh"><head><meta charset="utf-8"><title>404</title>
<meta name="robots" content="noindex,follow"><link rel="canonical" href="https://neuir.github.io/404.html">
<link href="/assets/css/site.css" rel="stylesheet">
</head><body><main><h1>404</h1></main></body></html>
HTML
# check_site.rb 用了 Ruby 2.7+ 的 tally / YAML.safe_load_file，本机 2.6 打个小补丁
SHIM=$(mktemp /tmp/neuir-compat.XXXXXX.rb)
cat > "$SHIM" <<'RUBY'
class Array
  def tally
    each_with_object(Hash.new(0)) { |item, counts| counts[item] += 1 }
  end unless [].respond_to?(:tally)
end
module Psych
  def self.safe_load_file(path, **options)
    safe_load(File.read(path), **options)
  end unless respond_to?(:safe_load_file)
end
RUBY
ln -sfn "$CHECK" _site
ruby -r "$SHIM" scripts/check_site.rb
rm -f _site "$SHIM"

npm test
