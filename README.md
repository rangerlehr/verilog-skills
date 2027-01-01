# verilog_skill — Verilog 开发规范 Skill

一套面向 **RTL 设计 → 仿真验证 → 代码检查 → 上板固件** 全链路的 Verilog 开发规范集，以 Skill（可被 AI 助手加载的规范包）形式组织。

- **语法基线**：IEEE 1364-2001（Verilog-2001）可综合子集
- **组织方式**：6 个相互独立、可渐进完善的部分；规则**按主题归并**，不区分资料来源
- **工具链**：Vivado / Quartus 并用，可按需扩展到其他厂家（见下文"工具链约定"）

## 六部分与完成状态

| # | 部分 | 路径 | 状态 |
|---|------|------|------|
| 01 | 文件格式 | [`references/01-file-format/`](references/01-file-format/README.md) | 部分填充：文件头 + 代码 Format 已完成；逻辑设计文档、Register Mapping 为占位 |
| 02 | 语法规范 | [`references/02-syntax-spec/`](references/02-syntax-spec/README.md) | **已填充，可直接使用** |
| 03 | 仿真激励 | [`references/03-sim-stimulus/`](references/03-sim-stimulus/README.md) | **已完成**：仿真规范 15 条 + 两个自检 tb 示例 |
| 04 | 代码检查 | [`references/04-code-check/`](references/04-code-check/README.md) | 部分填充：检查清单（144 项）已完成；工具链/抑制/门禁为占位 |
| 05 | 固件生成 | [`references/05-firmware-gen/`](references/05-firmware-gen/README.md) | 部分填充：约束规范已完成（14 条 CST 规则），其余为占位要点 |
| 06 | 参考设计 | [`references/06-reference-design/`](references/06-reference-design/README.md) | **已完成**：设计方法 20 条、速度面积 15 条、CDC 14 条、调试 14 条 + 12 个参数化模块 |

入口文件为 [`SKILL.md`](SKILL.md)：给出六部分导航、加载顺序与使用方式。

## 目录结构

```
verilog_skill/
├── SKILL.md                     # Skill 入口：元数据 + 导航 + 使用流程
├── README.md                    # 本文件：项目说明与进度
├── references/                  # 六部分规范正文
│   ├── 01-file-format/          #   文件格式（文件头 + 代码 Format 已完成，另两份占位）
│   ├── 02-syntax-spec/          #   语法规范（130 条规则，5 篇）
│   ├── 03-sim-stimulus/         #   仿真激励（15 条规范 + 3 个 tb/激励源文件）
│   ├── 04-code-check/           #   代码检查（144 项清单）
│   ├── 05-firmware-gen/         #   固件生成（约束 14 条已完成，其余占位）
│   └── 06-reference-design/     #   参考设计（方法 63 条 + 模块清单）
├── assets/
│   ├── templates/               # 可直接复制的骨架
│   │   ├── file_header.txt      #   文件头模板
│   │   └── pkt_pipe.v           #   RTL 六小节骨架
│   └── modules/                 # 12 个参数化模块（只改 parameter 即可复用）
└── scripts/
    ├── README.md                # 脚本规划
    └── skill_stats.py           # 统计各部分体量与任务读取量（维护用）
```

## 02 语法规范导读

| 文件 | 内容 |
|------|------|
| [`README.md`](references/02-syntax-spec/README.md) | 适用范围、规则级别、Verilog-2001 边界、章节索引、条目统计 |
| [`01-lexical-naming.md`](references/02-syntax-spec/01-lexical-naming.md) | 大小写、命名约定与缩写表、保留字、常量字面量、注释、编译指令、排版 |
| [`02-module-port-declaration.md`](references/02-syntax-spec/02-module-port-declaration.md) | 模块骨架与小节顺序、端口分组、参数、位宽、类型声明、例化 |
| [`03-expression-statements.md`](references/02-syntax-spec/03-expression-statements.md) | 表达式求值、括号与空格、操作符、赋值语义、always、条件判断、循环、函数 |
| [`04-synthesis-style.md`](references/02-syntax-spec/04-synthesis-style.md) | 组合/时序模板、复位、时钟、状态机、Latch、存储推断、CDC、流水线 |
| [`05-design-partition.md`](references/02-syntax-spec/05-design-partition.md) | 层次结构、模块划分、参数传递一致性、资源共享、时钟域分离 |

## 03 仿真激励导读

| 文件 | 内容 |
|------|------|
| [`README.md`](references/03-sim-stimulus/README.md) | 仿真规范 15 条：tb 结构、时钟复位、定向/随机激励、参考模型、自检结论、断言、覆盖率、回归、波形、门级仿真、阶段划分 |
| [`tb_pkt_pipe.v`](references/03-sim-stimulus/tb_pkt_pipe.v) | 单时钟自检 tb 模板（握手 + 超时 + 退出码） |
| [`tb_fifo_async.v`](references/03-sim-stimulus/tb_fifo_async.v) | 双时钟自检 tb 示例（两个独立时钟 + 参考队列） |
| [`prbs_gen.v`](references/03-sim-stimulus/prbs_gen.v) | 参数化伪随机激励源（LFSR） |

## 06 参考设计导读

| 文件 | 编号 | 内容 |
|------|------|------|
| [`README.md`](references/06-reference-design/README.md) | — | 三层内容（想清楚 → 做取舍 → 落地）与维护规则 |
| [`01-design-method.md`](references/06-reference-design/01-design-method.md) | `DM-01` ~ `DM-20` | 五步流程、模块划分、时钟复位、流水线、状态机、存储、可靠性 |
| [`02-speed-area.md`](references/06-reference-design/02-speed-area.md) | `SA-01` ~ `SA-15` | 加法器、比较器、`if`/`case`、关键路径、资源共享、IOB、扇出 |
| [`03-cdc.md`](references/06-reference-design/03-cdc.md) | `CDC-01` ~ `CDC-14` | 亚稳态、同步器、脉冲、握手、异步 FIFO、格雷码、约束 |
| [`04-debug.md`](references/06-reference-design/04-debug.md) | `DBG-01` ~ `DBG-14` | 现象分类、波形定位、片上仪表、故障速查、复现归档 |
| [`05-modules.md`](references/06-reference-design/05-modules.md) | 12 个模块 | 参数表、端口、时序、使用/禁用条件、例化片段 |

## 工具链约定

| 项 | 约定 |
|----|------|
| 主要环境 | Vivado、Quartus 并行支持 |
| 扩展方式 | 新增厂家时，**不新建文件**，在对应主题文件内用"厂商差异"小节并列（列：特性 / Vivado / Quartus / 通用做法） |
| 通用优先 | 凡是 Verilog-2001 标准能表达的内容，一律用标准写法，不引入厂商属性 |
| 必须区分处 | 约束文件语法、综合属性、IP 例化方式、存储器原语、时钟资源原语 |
| 约束落点 | `references/05-firmware-gen/` 下的约束与实现主题文件 |

## Skill 结构与加载策略

> 本节的数字由 `python scripts/skill_stats.py` 生成，改内容后重跑并更新，别手抄。

### 1. 三层加载：成本不在"skill 有多大"

| 层 | 内容 | 什么时候进上下文 | 成本 |
|----|------|------------------|------|
| `description` | 触发判断用的关键词 | **常驻** | ≈150 token，每轮都付 |
| `SKILL.md` | 路由表 + 任务读取路径 + 16 条硬性约束 + 维护约定 | 触发时全读 | ≈1.8k |
| `references/` | 各部分正文 | **按任务读** | 5k ~ 24k / 次 |

由此得到两条推论：

1. **拆分 skill 不会减少正文读取量**——还是同一批文件，只是多出 N 份 `description` 常驻（每份上百 token，每轮都付）与一次"该读哪个 skill"的路由判断。
2. 真正决定成本的是**读哪几个文件**。所以 `SKILL.md` 里放的是"任务 → 文件清单"，不是内容摘要；每部分 README 顶部放的是"讲什么 / 什么时候读我 / 别在这找"。

### 2. 实测规模（估算）

| 部分 | 文件 | 行数 | ≈token |
|------|-----:|-----:|-------:|
| SKILL.md（入口） | 1 | 85 | 1.8k |
| 01 文件格式 | 4 | 882 | 9.9k |
| 02 语法规范 | 6 | 2974 | 30.7k |
| 03 仿真激励 | 4 | 891 | 9.3k |
| 04 代码检查 | 2 | 431 | 6.8k |
| 05 固件生成 | 2 | 407 | 4.9k |
| 06 参考设计 | 6 | 2448 | 27.0k |
| assets（模板 + 模块） | 14 | 1414 | 15.8k |
| **合计** | | | **106.1k** |

token 为粗略估算（中文 ×0.7 + 其余 ÷3.5），只用于横向比较与量级判断。

### 3. 任务读取路径

| 任务 | 必读 | ≈token | 不必读 |
|------|------|-------:|--------|
| 写一个新模块 | SKILL + `02/README` + `02/01` + `02/02` + `01/01-code-format` + `pkt_pipe.v` | 24k | 03 / 04 / 05 |
| 只改一处写法或查一条规则 | `02/README`（定位到篇）+ 对应单篇 | 8k | 其余全部 |
| 写 / 改 testbench | SKILL + `03/README` + `03/tb_pkt_pipe.v` | 8k | 05 |
| 代码检查 | SKILL + `04/01-checklist.md` | 8k | 06 |
| 约束 / 综合 / 时序 | SKILL + `05/01-constraints.md` | 5k | 02 全文 |
| 跨时钟域方案 | SKILL + `06/03-cdc.md` + `06/05-modules.md` | 14k | 01 |
| 上板异常定位 | SKILL + `06/04-debug.md` | 6k | 01 / 02 |
| 设计方法 / 方案评审 | SKILL + `06/01-design-method.md` | 7k | 03 / 05 |

**全库通读约 106k（references 部分约 89k）**，任何任务都不需要这样做——需要时按"索引 → 单篇 → 小节"逐级下钻。

### 4. 为什么保持单 skill

不是"内容少所以不用拆"，而是**内容之间是网状引用，拆开就断**：

| 耦合 | 具体表现 | 拆开后的后果 |
|------|----------|--------------|
| 编号契约 | `LEX-19`/`MOD-02` 定义在 01，被 02/03/04/06 引用 | 引用到不存在的编号，无法自动校验 |
| 清单由规则生成 | 04 的检查清单从 02/05 的速查表逐条抽取 | 要么复制一份（双份维护），要么跨仓读（CI 复杂化） |
| 版式与语法分层 | 版式规则定义在 01，编号空间与 02 共用 | 两处编号空间会漂移 |
| 任务跨部分 | 写模块要 02+01；改完要 03/04；出错要 06 | 每次任务触发 2~3 个 skill，多付 description 与路由 |
| 版本同步 | 单仓单历史，改编号一次提交 | 6 份 CHANGELOG，容易不同步 |

### 5. 拆分阈值（达到任一条再议）

| 信号 | 阈值 | 现状 |
|------|------|------|
| 单次任务读取量 | 稳定 > 40k 且靠索引裁不下去 | 最坏 24k（写新模块） |
| 单部分体量 | > 30k 且任务常整部读 | 02 = 30.7k，但写模块只读 2 篇 ≈12k，未触发 |
| 受众分裂 | 某部分要独立给他人 / CI 用，且对方不需要其余部分 | 04 最可能（清单可单独消费） |
| 更新节奏脱钩 | 某部分与其余几乎无交叉引用，且工具依赖重 | 05（约束到固件）最接近 |
| 多人并行维护 | 各部分由不同人负责、冲突频繁 | 暂无 |

### 6. 如果要拆，按"使用时刻"拆 3 块，不要按 6 部分拆

| 拟拆 skill | 含 | 触发场景 | 边界说明 |
|------------|----|----------|----------|
| `verilog-rtl` | 01 + 02 + 06 | 写 / 改 / 评审 RTL，方案选择 | 三者强耦合（版式、规则、方法互为引用），必须同体 |
| `verilog-verify` | 03 + 04 | 搭 tb、按清单检查 | 对 `verilog-rtl` 是**单向引用**（引编号），可以只读不写 |
| `verilog-deliver` | 05 | 约束、综合、时序、固件 | 与其它块交叉最少，工具依赖最重，最适合独立 |

**不要拆的组合**：02 与 06（06 的模块是"照 02 规则写出来的"，方法条目大量引用 02 的编号）；01 与 02（版式与语法共用编号空间）。

### 7. 维护规则

1. 改完内容跑 `python scripts/skill_stats.py`，同步更新第 2、3 节的数字与 `SKILL.md` 的读取路径表。
2. `SKILL.md` 守 **2k token** 红线（现 1.8k）；超了就把细节下沉到 `references/`，入口只留路由、硬性约束与约定。
3. 新增一个部分时必须同时做四件事：加路由行、加读取路径行、给该部分 README 加 3 行头（讲什么 / 什么时候读我 / 别在这找）、把新编号前缀写进"引用与维护约定"。
4. 改了某部分的范围，第一件事是改它的 3 行头——那三行是这个部分对外的"接口"。

## 分支与提交约定

- `main`：稳定基线，只接收已评审的合并
- `develop`：日常开发分支，所有内容补充在 `develop` 上进行
- 提交信息：`<type>(<scope>): <subject>`，如 `docs(syntax): 补充状态机编码规范`

## 内容维护规则

1. **零来源标注**：正文不写资料来源、文档名、编号、作者、密级；规则直接陈述。
2. **按主题归并**：新增参考资料或手写规则，并入已有主题文件，不新建"某类来源专属"文件。
3. **过时规则保留 + 放宽**：旧做法写清"在什么条件下允许"，不直接删除。
4. **冲突以新覆盖旧**：冲突时新规则生效，旧规则降级为放宽项；决策理由写进条目说明。
5. **编号即契约**：规则编号（LEX/MOD/DEC/EXP/STM/SYN/CST/TB）与方法编号（DM/SA/CDC/DBG）是评审记录、工具映射、抑制注释的唯一引用键，改编号必须同步全库。
6. **方法与规则分开**：可判定的"必须/禁止"进 02/05（参与门禁统计）；带前提的经验进 06（不参与门禁，只做指引）。
