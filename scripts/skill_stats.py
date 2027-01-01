#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""统计本 skill 各部分体量，以及典型任务的读取量。

用途
----
1. 改完内容后核对 `README.md` 的「实测规模」与「任务读取路径」两张表是否过期；
2. 判断某个部分是否已经胀到需要拆分（阈值见 README 的「拆分阈值」）。

token 为**粗略估算**：中文字符 × 0.7 + 其余字符 ÷ 3.5。
只用于横向比较与量级判断，不要当成计费数字。

用法
----
    python scripts/skill_stats.py            # 两张表都打印（markdown）
    python scripts/skill_stats.py --parts    # 只打印部分体量
    python scripts/skill_stats.py --tasks     # 只打印任务读取量
"""

import argparse
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# (显示名, 入口/通配)  —— 顺序与 references 下的编号一致
PARTS = [
    ("SKILL.md（入口）", ["SKILL.md"]),
    ("01 文件格式", ["references/01-file-format"]),
    ("02 语法规范", ["references/02-syntax-spec"]),
    ("03 仿真激励", ["references/03-sim-stimulus"]),
    ("04 代码检查", ["references/04-code-check"]),
    ("05 固件生成", ["references/05-firmware-gen"]),
    ("06 参考设计", ["references/06-reference-design"]),
    ("assets（模板+模块）", ["assets"]),
]

# 典型任务：必读文件清单（与 SKILL.md 的「任务读取路径」保持一致）
TASKS = [
    ("写一个新模块", [
        "SKILL.md",
        "references/02-syntax-spec/README.md",
        "references/02-syntax-spec/01-lexical-naming.md",
        "references/02-syntax-spec/02-module-port-declaration.md",
        "references/01-file-format/01-code-format.md",
        "assets/templates/pkt_pipe.v",
    ]),
    ("只改一处写法 / 查一条规则", [
        "references/02-syntax-spec/README.md",
        "references/02-syntax-spec/04-synthesis-style.md",
    ]),
    ("写 / 改 testbench", [
        "SKILL.md",
        "references/03-sim-stimulus/README.md",
        "references/03-sim-stimulus/tb_pkt_pipe.v",
    ]),
    ("代码检查", [
        "SKILL.md",
        "references/04-code-check/01-checklist.md",
    ]),
    ("约束 / 综合 / 时序", [
        "SKILL.md",
        "references/05-firmware-gen/01-constraints.md",
    ]),
    ("跨时钟域方案", [
        "SKILL.md",
        "references/06-reference-design/03-cdc.md",
        "references/06-reference-design/05-modules.md",
    ]),
    ("上板异常定位", [
        "SKILL.md",
        "references/06-reference-design/04-debug.md",
    ]),
    ("设计方法 / 方案评审", [
        "SKILL.md",
        "references/06-reference-design/01-design-method.md",
    ]),
]


def est_tokens(path):
    """粗略估算一个文本文件的 token 数。"""
    try:
        text = open(path, encoding="utf-8", errors="replace").read()
    except OSError:
        return 0.0
    cjk = len(re.findall(r"[\u3400-\u9fff\uf900-\ufaff]", text))
    other = len(re.findall(r"[\x00-\x7f]", text))
    return cjk * 0.7 + other / 3.5


def expand(patterns):
    """把目录或通配展开成文件列表（递归，忽略 .git 与 .workbuddy）。"""
    out = []
    for pat in patterns:
        p = os.path.join(ROOT, pat)
        if os.path.isfile(p):
            out.append(p)
            continue
        for dirpath, dirnames, filenames in os.walk(p):
            dirnames[:] = [d for d in dirnames if d not in (".git", ".workbuddy", "__pycache__")]
            for f in filenames:
                if f.endswith((".md", ".v", ".vh", ".sv", ".txt", ".py", ".sh")):
                    out.append(os.path.join(dirpath, f))
    return out


def part_rows():
    rows = []
    for name, pats in PARTS:
        files = expand(pats)
        if not files:
            rows.append((name, 0, 0, 0.0))
            continue
        chars = sum(len(open(f, encoding="utf-8", errors="replace").read()) for f in files)
        lines = sum(open(f, encoding="utf-8", errors="replace").read().count("\n") + 1 for f in files)
        rows.append((name, len(files), chars, est_tokens_sum(files), lines))
    return rows


def est_tokens_sum(files):
    return sum(est_tokens(f) for f in files)


def main():
    ap = argparse.ArgumentParser(add_help=True)
    ap.add_argument("--parts", action="store_true", help="只打印部分体量表")
    ap.add_argument("--tasks", action="store_true", help="只打印任务读取量表")
    args = ap.parse_args()
    show_parts = args.parts or not (args.tasks or args.parts)
    show_tasks = args.tasks or not (args.tasks or args.parts)

    if not os.path.isdir(os.path.join(ROOT, "references")):
        print("找不到 references/，请在仓库内运行本脚本", file=sys.stderr)
        return 2

    if show_parts:
        print("### 各部分体量（估算）\n")
        print("| 部分 | 文件 | 行数 | ≈token |")
        print("|------|-----:|-----:|-------:|")
        total = 0.0
        rows = part_rows()
        for name, n, _chars, tok, lines in rows:
            total += tok
            print(f"| {name} | {n} | {lines} | {tok/1000:.1f}k |")
        print(f"| **合计** | | | **{total/1000:.1f}k** |")
        print()

    if show_tasks:
        print("### 任务读取量（估算）\n")
        print("| 任务 | 文件数 | ≈token |")
        print("|------|------:|-------:|")
        for name, files in TASKS:
            tok = sum(est_tokens(os.path.join(ROOT, f)) for f in files)
            print(f"| {name} | {len(files)} | {tok/1000:.1f}k |")
        print()

    return 0


if __name__ == "__main__":
    sys.exit(main())
