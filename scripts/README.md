# scripts

> 状态：**部分落地**。`skill_stats.py` 已可用；其余脚本为规划（随 03/04/05 部分补齐）。

## 已实现

| 脚本 | 归属 | 作用 | 依赖 |
|------|------|------|------|
| `skill_stats.py` | 维护（全库） | 统计各部分体量与典型任务的读取量，用于维护 `README.md` 的「Skill 结构与加载策略」两张表，并判断某部分是否胀到需要拆分 | Python 3，无第三方包 |

用法与输出：

```bash
python scripts/skill_stats.py            # 两张表都打印（markdown，可直接贴进 README）
python scripts/skill_stats.py --parts    # 只打印部分体量
python scripts/skill_stats.py --tasks    # 只打印任务读取量
```

token 为**粗略估算**（中文字符 × 0.7 + 其余字符 ÷ 3.5），只用于横向比较与量级判断，不要当成计费数字。脚本里的"任务 → 必读文件"清单与 `SKILL.md` 的「任务读取路径」表一一对应，改一处要同步另一处。

## 规划中

| 脚本 | 归属部分 | 作用 | 依赖 |
|------|----------|------|------|
| `lint.sh` | 04 代码检查 | 统一入口：verilator --lint-only + verible-verilog-lint，输出统一报告 | verilator, verible |
| `lint_baseline.txt` | 04 | 历史告警基线，只增不减的白名单 | — |
| `sim.sh` | 03 仿真激励 | 编译 + 运行单个用例（示例见 `references/03-sim-stimulus/tb_*.v` 的 `Run` 行），支持 `+seed=`，失败时保留波形 | iverilog / verilator |
| `regress.sh` | 03 | 批量跑用例集，汇总通过率与覆盖率 | 上述 + 覆盖率工具 |
| `cdc_check.sh` | 04 | 跨时钟域检查（工具封装） | 厂商工具 |
| `build.sh` | 05 固件生成 | 综合 + 实现 + 生成 bitstream，落产物与报告 | vivado / quartus |
| `release.sh` | 05 | 打包交付物 + 生成 sha256 清单 + 记录版本元数据 | git, sha256sum |

## 约定

- 脚本统一从工程根目录执行；脚本内部路径一律相对工程根（`skill_stats.py` 用 `os.path.dirname(__file__)` 反推根目录，可在任意目录调用）
- 任何脚本的失败必须返回非 0 退出码（供 CI 判定），不得 `exit 0` 掩盖失败
- 会产出文件的脚本输出到 `build/`（已被 `.gitignore` 忽略），不污染源码目录
- 脚本本身纳入版本管理，变更需提交说明
