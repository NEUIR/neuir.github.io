#!/usr/bin/env bash
# Preview the committed changes, then explicitly publish the displayed commit.
set -euo pipefail
cd "$(dirname "$0")/.."

case "${1:---preview}" in
  --preview) publish=false ;;
  --push) publish=true ;;
  *)
    echo '用法：scripts/publish.sh --preview 或 scripts/publish.sh --push <本地提交> <远端提交>' >&2
    exit 2
    ;;
esac

if [[ "$(git symbolic-ref --quiet --short HEAD || true)" != main ]]; then
  echo '请在 main 分支上预览或推送。' >&2
  exit 1
fi

head=$(git rev-parse HEAD)
remote=$(git ls-remote --exit-code origin refs/heads/main | cut -f1)
if [[ "$head" == "$remote" ]]; then
  echo '远端 main 已包含当前提交。'
  exit 0
fi
if ! git merge-base --is-ancestor "$remote" "$head" 2>/dev/null; then
  echo '远端 main 有本地尚未合入的提交，请先同步再预览。' >&2
  exit 1
fi

echo '本次会推送以下已经提交的改动：'
git --no-pager log --oneline "$remote..$head"
git --no-pager diff --stat "$remote..$head"
if ! $publish; then
  printf '\n核对后可执行：scripts/publish.sh --push %s %s\n' "$head" "$remote"
  exit 0
fi

if [[ "${2:-}" != "$head" || "${3:-}" != "$remote" || -n "$(git status --porcelain)" ]]; then
  echo '请清理工作区，并使用当前推送预览给出的两个完整提交号。' >&2
  exit 1
fi

bash scripts/validate.sh
if [[ "$(git rev-parse HEAD)" != "$head" || -n "$(git status --porcelain)" ]] ||
   [[ "$(git ls-remote --exit-code origin refs/heads/main | cut -f1)" != "$remote" ]]; then
  echo '校验期间本地或远端已变化，请重新预览。' >&2
  exit 1
fi

# The ancestor check above limits this to a fast-forward. The lease pins the reviewed remote commit.
git push --no-follow-tags --force-with-lease="refs/heads/main:$remote" origin "$head:refs/heads/main"
echo '提交已推送。部署结果请查看 GitHub Actions。'
