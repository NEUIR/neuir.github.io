#!/usr/bin/env bash
# Build and verify the production site with the same dependencies as CI.
set -euo pipefail
cd "$(dirname "$0")/.."

case "${1:-}" in
  "")
    temp_dir=$(mktemp -d)
    trap 'rm -rf -- "$temp_dir"' EXIT
    site="$temp_dir/site"
    ;;
  --deployment)
    site="_site"
    ;;
  *)
    echo '用法：scripts/validate.sh [--deployment]' >&2
    exit 2
    ;;
esac

for script in _scripts/*.js; do
  node --check "$script"
done
npm test
JEKYLL_ENV=production bundle exec jekyll build --disable-disk-cache --destination "$site"
bundle exec ruby scripts/check_site.rb "$site"
node --check "$site/assets/js/site.js"
node --check "$site/assets/js/search.js"
