#!/usr/bin/env python3
"""BA 助手产出文件检查：frontmatter 完整性 + 来源摘录校验。

用法（在仓库根目录运行）：
    python check_doc.py <文件> [<文件> ...]

检查内容：
1. frontmatter 必填字段是否齐全，status 取值是否合法，pending 是否为整数，
   status 为 confirmed 时 pending 是否为 0（对应异常 E2）。
2. 每个〔src: 路径｜「摘录」〕中的摘录，是否逐字出现在源文件里（对应异常 E5）。
   路径先按被检查文件所在目录解析，找不到再按当前目录（仓库根）解析。

全部通过时退出码为 0，否则为 1。只依赖 Python 标准库。
"""
import re
import sys
from pathlib import Path

REQUIRED = ["type", "project", "id", "date", "status", "pending", "source"]
STATUSES = {"draft", "confirmed", "superseded"}
SRC_RE = re.compile(r"〔src:\s*(?P<path>[^｜〕]+?)\s*｜「(?P<quote>[^」]+)」〕")


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8-sig").replace("\r\n", "\n")


def check_frontmatter(text: str) -> list[str]:
    m = re.match(r"---\n(.*?)\n---\n", text, re.S)
    if not m:
        return ["[E2] 缺少 frontmatter。建议：在文件开头补上 --- 包围的 frontmatter"]
    fields = {}
    for line in m.group(1).splitlines():
        if ":" in line and not line.startswith((" ", "\t", "#")):
            key, _, value = line.partition(":")
            fields[key.strip()] = value.split("#", 1)[0].strip()
    errors = []
    missing = [k for k in REQUIRED if k not in fields or fields[k] == ""]
    if missing:
        errors.append(f"[E2] frontmatter 缺少字段：{', '.join(missing)}。建议：补全后重新检查")
    status = fields.get("status")
    if status and status not in STATUSES:
        errors.append(f"[E2] status 取值无效：{status}。建议：使用 draft / confirmed / superseded")
    pending = fields.get("pending")
    if pending and not pending.isdigit():
        errors.append(f"[E2] pending 不是整数：{pending}")
    elif status == "confirmed" and pending and int(pending) > 0:
        errors.append(f"[E2] status 为 confirmed 但 pending 为 {pending}。建议：先清零待确认项，或改回 draft")
    return errors


def check_quotes(doc: Path, text: str) -> tuple[int, list[str]]:
    errors, count, cache = [], 0, {}
    for m in SRC_RE.finditer(text):
        count += 1
        rel, quote = m.group("path"), m.group("quote")
        src = next((p for p in (doc.parent / rel, Path(rel)) if p.is_file()), None)
        if src is None:
            errors.append(f"[E7] 源文件不存在：{rel}")
            continue
        if src not in cache:
            cache[src] = read(src)
        if quote not in cache[src]:
            errors.append(f"[E5] 无法溯源：「{quote}」不在 {rel} 中。建议：核对原文，改为逐字摘录或删除该条")
    return count, errors


def main(argv: list[str]) -> int:
    if not argv:
        print(__doc__)
        return 1
    failed = False
    for arg in argv:
        doc = Path(arg)
        if not doc.is_file():
            print(f"{arg}\n  [E7] 文件不存在")
            failed = True
            continue
        text = read(doc)
        fm_errors = check_frontmatter(text)
        n, q_errors = check_quotes(doc, text)
        errors = fm_errors + q_errors
        print(f"{arg}：摘录 {n} 条，问题 {len(errors)} 个")
        for e in errors:
            print(f"  {e}")
        failed = failed or bool(errors)
    print("检查通过" if not failed else "检查未通过")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
