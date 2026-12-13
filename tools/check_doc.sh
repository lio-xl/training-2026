#!/usr/bin/env bash
# BA 助手产出文件检查：frontmatter 完整性 + 来源摘录校验。
# 只依赖 bash、awk、grep，不需要 Python。
#
# 用法（在仓库根目录运行）：
#   bash tools/check_doc.sh <文件> [<文件> ...]
#
# 检查内容：
# 1. frontmatter 必填字段是否齐全，status 取值是否合法，pending 是否为整数，
#    status 为 confirmed 时 pending 是否为 0（异常 E2）。
# 2. 每个〔src: 路径｜「摘录」〕中的摘录，是否逐字出现在源文件里（异常 E5、E7）。
#    路径先按被检查文件所在目录解析，找不到再按当前目录（仓库根）解析。
#
# 全部通过时退出码为 0，否则为 1。

export LC_ALL=C   # 按字节处理，避免不同环境的中文编码设置影响匹配

if [ "$#" -eq 0 ]; then
  echo "用法：bash tools/check_doc.sh <文件> [<文件> ...]"
  exit 1
fi

REQUIRED="type project id date status pending source"
overall=0

fm_value() {  # 从 frontmatter 文本中取某个字段的值
  printf '%s\n' "$1" | awk -v k="$2" '
    index($0, k ":") == 1 {
      v = substr($0, length(k) + 2)
      sub(/[ \t]+#.*$/, "", v)
      gsub(/^[ \t]+|[ \t]+$/, "", v)
      print v
      exit
    }'
}

for doc in "$@"; do
  if [ ! -f "$doc" ]; then
    echo "$doc"
    echo "  [E7] 文件不存在"
    overall=1
    continue
  fi

  dir=$(dirname "$doc")
  content=$(tr -d '\r' < "$doc")
  errors=()

  # ---- frontmatter ----
  if [ "$(printf '%s\n' "$content" | head -n 1)" != "---" ]; then
    errors+=("[E2] 缺少 frontmatter。建议：在文件开头补上 --- 包围的 frontmatter")
  else
    fm=$(printf '%s\n' "$content" | awk 'NR == 1 { next } /^---$/ { exit } { print }')
    missing=""
    for key in $REQUIRED; do
      [ -z "$(fm_value "$fm" "$key")" ] && missing="$missing $key"
    done
    [ -n "$missing" ] && errors+=("[E2] frontmatter 缺少字段：${missing# }。建议：补全后重新检查")

    status=$(fm_value "$fm" status)
    pending=$(fm_value "$fm" pending)
    case "$status" in
      ""|draft|confirmed|superseded) ;;
      *) errors+=("[E2] status 取值无效：$status。建议：使用 draft / confirmed / superseded") ;;
    esac
    if [ -n "$pending" ]; then
      if ! printf '%s' "$pending" | grep -qE '^[0-9]+$'; then
        errors+=("[E2] pending 不是整数：$pending")
      elif [ "$status" = "confirmed" ] && [ "$pending" -gt 0 ]; then
        errors+=("[E2] status 为 confirmed 但 pending 为 $pending。建议：先清零待确认项，或改回 draft")
      fi
    fi
  fi

  # ---- 来源摘录 ----
  count=0
  while IFS=$'\t' read -r path quote; do
    [ -z "$path" ] && continue
    count=$((count + 1))
    if [ -f "$dir/$path" ]; then
      src="$dir/$path"
    elif [ -f "$path" ]; then
      src="$path"
    else
      errors+=("[E7] 源文件不存在：$path")
      continue
    fi
    if ! tr -d '\r' < "$src" | grep -qF -- "$quote"; then
      errors+=("[E5] 无法溯源：「$quote」不在 $path 中。建议：核对原文，改为逐字摘录或删除该条")
    fi
  done < <(printf '%s\n' "$content" | awk '
    BEGIN { open = "〔src:"; close_ = "〕"; sep = "｜「"; qend = "」" }
    {
      line = $0
      while ((s = index(line, open)) > 0) {
        rest = substr(line, s + length(open))
        e = index(rest, close_)
        if (e == 0) break
        item = substr(rest, 1, e - 1)
        p = index(item, sep)
        if (p > 0) {
          path = substr(item, 1, p - 1)
          q = substr(item, p + length(sep))
          if (substr(q, length(q) - length(qend) + 1) == qend) q = substr(q, 1, length(q) - length(qend))
          gsub(/^[ \t]+|[ \t]+$/, "", path)
          print path "\t" q
        }
        line = substr(rest, e + length(close_))
      }
    }')

  echo "$doc：摘录 $count 条，问题 ${#errors[@]} 个"
  for e in "${errors[@]}"; do echo "  $e"; done
  [ "${#errors[@]}" -gt 0 ] && overall=1
done

if [ "$overall" -eq 0 ]; then echo "检查通过"; else echo "检查未通过"; fi
exit "$overall"
