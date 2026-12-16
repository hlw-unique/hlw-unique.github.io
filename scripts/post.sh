#!/usr/bin/env bash
# Quiet + Hugo 的写作/发布入口。
#
#   ./scripts/post.sh new "标题" [slug] [--no-open]
#   ./scripts/post.sh list
#   ./scripts/post.sh preview
#   ./scripts/post.sh publish <slug|路径> [--no-push] [--keep-date]
#   ./scripts/post.sh url <slug|路径>
#
# 新建的文章一定有 Hugo front matter（draft: true），不要在 Quiet 里直接新建 md。

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

POSTS_DIR="content/posts"
ASSETS_DIR="content/.assets"
SITE_URL="https://hlw-unique.github.io"

die()  { printf 'error: %s\n' "$*" >&2; exit 1; }
info() { printf '%s\n' "$*"; }
now()  { date +%Y-%m-%dT%H:%M:%S%:z; }

# 取 front matter 里某个字段的值（YAML，一行）
fm_get() {
  local file="$1" key="$2"
  awk -v k="$key" '
    NR==1 && $0=="---" { infm=1; next }
    infm && $0=="---" { exit }
    infm && index($0, k ":")==1 { sub("^" k ": *", ""); gsub(/^"|"$/, ""); print; exit }
  ' "$file"
}

# 正文（去掉 front matter）是否为空
body_chars() {
  awk '
    NR==1 && $0=="---" { infm=1; next }
    infm && $0=="---" { infm=0; next }
    !infm { printf "%s", $0 }
  ' "$1" | tr -d '[:space:]' | wc -c | tr -d ' '
}

require_yaml() {
  local first
  first="$(head -n 1 "$1")"
  [[ "$first" == "---" ]] || die "$1 没有 YAML front matter（第一行应为 ---）；用 ./scripts/post.sh new 新建文章"
}

resolve_post() {
  local arg="${1:?缺少文章名或路径}"
  local candidates=("$arg" "content/posts/$arg.md" "content/posts/$arg")
  local c
  for c in "${candidates[@]}"; do
    [[ -f "$c" ]] && { printf '%s\n' "$c"; return 0; }
  done
  die "找不到文章: $arg"
}

slug_of() {
  local file="$1" slug
  slug="$(fm_get "$file" slug)"
  [[ -n "$slug" ]] || slug="$(basename "$file" .md)"
  printf '%s\n' "$slug"
}

cmd_new() {
  [[ $# -ge 1 && -n "${1:-}" ]] || die '用法: ./scripts/post.sh new "标题" [slug] [--no-open]'
  local title="$1"; shift
  local slug="" no_open=0
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --no-open) no_open=1 ;;
      *) slug="$1" ;;
    esac
    shift
  done
  slug="${slug:-$(date +%Y-%m-%d-%H%M%S)}"
  slug="${slug%.md}"

  local file="$POSTS_DIR/$slug.md"
  [[ ! -e "$file" ]] || die "$file 已存在"

  hugo new "content/posts/$slug.md" >/dev/null
  require_yaml "$file"

  # hugo 用文件名生成英文标题，这里换成真正的中文标题
  local esc
  esc="$(printf '%s' "$title" | sed -e 's/[&\\|]/\\&/g' -e 's/"/\\"/g')"
  sed -i "0,/^title:.*/s|^title:.*|title: \"$esc\"|" "$file"

  grep -q '^draft:' "$file" && sed -i 's/^draft:.*/draft: true/' "$file"

  info "已创建 $file"
  info "  标题: $(fm_get "$file" title)"
  info "  下一步: 写完后 ./scripts/post.sh publish $slug"
  info "  预览:   ./scripts/post.sh preview"

  if [[ $no_open -eq 0 ]] && command -v quiet >/dev/null 2>&1; then
    quiet open "content/posts/$slug.md" || info "提示: Quiet 没打开，可手动打开 $file"
  fi
}

cmd_list() {
  local f title draft
  local found=0
  for f in "$POSTS_DIR"/*.md; do
    [[ -e "$f" ]] || continue
    [[ "$(basename "$f")" == "_index.md" ]] && continue
    grep -qE '^draft:[[:space:]]*true' "$f" || continue
    title="$(fm_get "$f" title)"
    [[ -n "$title" ]] || title="$(basename "$f" .md)"
    printf '%-40s  %s\n' "$(basename "$f" .md)" "$title"
    found=1
  done
  [[ $found -eq 1 ]] || info "没有草稿（draft: true）"
}

cmd_preview() {
  exec hugo server -D --navigateToChanged --disableFastRender
}

cmd_publish() {
  local target="" push=1 keep_date=0
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --no-push) push=0 ;;
      --keep-date) keep_date=1 ;;
      *) target="$1" ;;
    esac
    shift
  done
  [[ -n "$target" ]] || die '用法: ./scripts/post.sh publish <slug|路径> [--no-push] [--keep-date]'

  local file rel title desc
  file="$(resolve_post "$target")"
  rel="$file"
  require_yaml "$file"

  title="$(fm_get "$file" title)"
  [[ -n "$title" ]] || die "$file 缺少 title"
  desc="$(fm_get "$file" description)"
  [[ -n "$desc" ]] || info "提醒: description 为空（会用作摘要/SEO，建议补上）"

  local chars
  chars="$(body_chars "$file")"
  [[ "$chars" -ge 20 ]] || die "正文几乎为空（${chars} 字符），先写点内容"

  local backup="$file.publish.bak"
  cp "$file" "$backup"
  local rolled_back=0
  rollback() {
    [[ $rolled_back -eq 1 ]] && return
    rolled_back=1
    mv -f "$backup" "$file"
    info "已回滚 $file"
  }
  trap rollback ERR

  local ts
  ts="$(now)"
  sed -i 's/^draft:.*/draft: false/' "$file"
  if [[ $keep_date -eq 0 ]]; then
    local d
    d="$(fm_get "$file" date)"
    if [[ -n "$d" ]]; then
      sed -i "s|^date:.*|date: $ts|" "$file"
    fi
  fi
  if grep -q '^lastmod:' "$file"; then
    sed -i "s|^lastmod:.*|lastmod: $ts|" "$file"
  else
    sed -i "0,/^date:.*/s|^date:.*|&\nlastmod: $ts|" "$file"
  fi

  info "构建检查: hugo --gc --minify"
  if ! hugo --gc --minify --quiet; then
    rollback
    die "构建失败，未提交（检查上面 Hugo 的报错）"
  fi
  rm -f "$backup"
  trap - ERR

  info "提交: $rel"
  git add -- "$rel" "$ASSETS_DIR"
  git commit -m "post: $title" -- "$rel" "$ASSETS_DIR"

  if [[ $push -eq 1 ]]; then
    local branch
    branch="$(git rev-parse --abbrev-ref HEAD)"
    info "推送: origin $branch"
    git push origin "HEAD:$branch"
  else
    info "已提交，未推送（--no-push）"
  fi

  info "线上地址: $SITE_URL/posts/$(slug_of "$file")/"
  info "部署进度: https://github.com/hlw-unique/hlw-unique.github.io/actions"
}

cmd_url() {
  local file
  file="$(resolve_post "${1:?用法: ./scripts/post.sh url <slug|路径>}")"
  printf '%s/posts/%s/\n' "$SITE_URL" "$(slug_of "$file")"
}

cmd_help() {
  sed -n '3,10p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

case "${1:-help}" in
  new)     shift; cmd_new "$@" ;;
  list|ls) cmd_list ;;
  preview|serve) cmd_preview ;;
  publish) shift; cmd_publish "$@" ;;
  url)     shift; cmd_url "$@" ;;
  help|-h|--help) cmd_help ;;
  *) die "未知命令: $1（./scripts/post.sh help 查看用法）" ;;
esac
