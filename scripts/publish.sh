#!/usr/bin/env bash
# 先校验、再提交推送，并提示部署状态页。用法：
#   scripts/publish.sh "补充 ACL 2026 论文"
set -euo pipefail
cd "$(dirname "$0")/.."

message="${1:-Update site content}"

if [ -n "$(git status --porcelain)" ]; then
  bash scripts/validate.sh
else
  echo "没有待提交的改动。"
  exit 0
fi

git add -A
git commit -q -m "$message"
git push -q origin main
echo "已推送：$(git log --oneline -1)"
echo "构建约 100 秒后可看 https://github.com/NEUIR/neuir.github.io/actions"
