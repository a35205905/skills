#!/usr/bin/env bash
# 用法：
#   package.sh <專案路徑> <exclude 檔> <輸出目錄>      複製、排除、掃描、壓縮
#   package.sh --zip-only <輸出目錄>/<專案名>          只重新掃描並壓縮已修改的副本
set -euo pipefail

scan() {
  local dir="$1"
  echo '== 機密掃描 =='
  local hits
  hits=$(grep -rInE \
    -e '-----BEGIN [A-Z ]*PRIVATE KEY-----' \
    -e 'AKIA[0-9A-Z]{16}' \
    -e '(ghp|gho|ghs|github_pat|glpat)[-_][A-Za-z0-9_]{16,}' \
    -e 'xox[abpr]-[A-Za-z0-9-]{10,}' \
    -e '\bsk-[A-Za-z0-9]{20,}' \
    -e '[A-Za-z_]*(token|secret|passw(or)?d|_pat|api_?key)[A-Za-z_]*["'"'"']?[[:space:]]*[:=][[:space:]]*["'"'"']?[A-Za-z0-9_+/-]{12,}' \
    -i "$dir" 2>/dev/null | grep -vE '\.(lock|min\.js)[:]' || true)
  local envs
  envs=$(find "$dir" -name '.env*' ! -name '.env.example' ! -name '.env.*.example' 2>/dev/null || true)
  if [[ -z "$hits$envs" ]]; then
    echo '未發現疑似機密。'
  else
    [[ -n "$envs" ]] && echo "疑似環境檔：" && echo "$envs"
    [[ -n "$hits" ]] && echo "疑似機密（請逐筆人工確認）：" && echo "$hits" | cut -c1-200
  fi
}

zipit() {
  local stage="$1"
  local parent name
  parent=$(cd "$(dirname "$stage")" && pwd)
  name=$(basename "$stage")
  rm -f "$parent/$name.zip"
  (cd "$parent" && zip -qr "$name.zip" "$name" -x '*.DS_Store')
  echo "== 完成 =="
  echo "$parent/$name.zip"
}

if [[ "${1:-}" == '--zip-only' ]]; then
  stage="${2:?需要副本目錄}"
  scan "$stage"
  zipit "$stage"
  exit 0
fi

src="${1:?需要專案路徑}"
excl="${2:?需要 exclude 檔}"
out="${3:?需要輸出目錄}"
src=$(cd "$src" && pwd)
name=$(basename "$src")
stage="$out/$name"

mkdir -p "$out"
if [[ -e "$stage" ]]; then
  echo "輸出位置已存在：$stage（請換一個輸出目錄或自行確認後移除）" >&2
  exit 1
fi

# rsync 會保留目錄本身，所以只排除佔位檔時，空目錄仍會留下
rsync -a --exclude='.git/' --exclude-from="$excl" "$src/" "$stage/"

echo '== 交付包內容（前兩層） =='
(cd "$stage" && find . -maxdepth 2 | sort)

scan "$stage"
zipit "$stage"
