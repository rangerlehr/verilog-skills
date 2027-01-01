# 05 固件生成

> **讲什么**：14 条约束规则（`CST-01`~`CST-14`：时钟 / IO / 例外 / CDC / PLL / 综合设置 / 资源上限）+ 厂商差异矩阵；综合、时序收敛、镜像、下载为占位。
> **什么时候读我**：写或审约束；跑综合看资源；读时序报告判收敛；出 bitstream 与下载固化。
> **别在这找**：RTL 写法（→ 02）、功能验证（→ 03）、上板异常定位（→ `06/04-debug.md`）。

> 状态：**部分填充**。约束规范已完成（`01-constraints.md`，14 条 CST 规则），其余章节为占位要点。
> 补充原则：**不按厂商拆文件**。同一主题内用"厂商差异"表格并列 Vivado / Quartus / 通用做法，新增厂家时追加一列。

## 目的与边界

规定"从 RTL 到可运行的固件"：器件与工具链、约束编写、综合与实现、时序收敛判据、bitstream/启动镜像生成、版本与校验、下载与固化流程、产物归档。

**不负责**：RTL 写法（→ 02）、功能验证（→ 03）、静态检查（→ 04）、上板后的功能异常定位（→ `06-reference-design/04-debug.md`）。

## 本目录文件

| 文件 | 状态 | 内容 |
|------|------|------|
| [`01-constraints.md`](01-constraints.md) | 已完成 | 时钟/IO/例外/CDC 约束、PLL 使用、综合设置、资源上限、自审清单（CST-01 ~ CST-14） |
| `02-synthesis.md` | 计划 | 综合策略与报告判读 |
| `03-timing-closure.md` | 计划 | 时序收敛判据与迭代流程 |
| `04-bitstream-image.md` | 计划 | 固件产物与镜像生成 |
| `05-programming.md` | 计划 | 下载与固化流程 |

## 厂商差异矩阵

同一件事在不同工具链下的对应物。写正文规则时，**规则只写通用做法**，差异项进下表。

| 主题 | Vivado | Quartus | 通用做法 |
|------|--------|---------|----------|
| 时序约束 | `.xdc`（XDC，SDC 子集 + 厂商扩展） | `.sdc`（SDC） | 用 SDC 语法子集写，避免厂商专有命令 |
| 物理/管脚约束 | XDC 中的 `set_property PACKAGE_PIN` | `.qsf` 中的 `set_location_assignment` | 管脚清单单独维护成表格，再由脚本生成 |
| 工程文件 | `.xpr` + `.xci`（IP） | `.qpf`/`.qsf` + `.qip`（IP） | 工程文件与生成物不入库，用脚本重建 |
| 综合属性 | `(* ram_style = "block" *)`、`KEEP`、`DONT_TOUCH` | `(* ramstyle = "M9K" *)`、`keep`、`preserve` | 属性只用于纠正推断，不做常规优化手段 |
| 时钟资源 | MMCM / PLL（Clocking Wizard），`BUFG`/`BUFGCE` | PLL（ALTPLL/IOPLL），全局时钟网络 | RTL 只用端口时钟，PLL 用 IP |
| 存储器 IP | Block Memory Generator（`.coe` 初始化） | RAM: 2-Port / ROM IP（`.mif` 初始化） | 容量小用推断，容量大或需特殊端口用 IP |
| 时序报告 | `report_timing_summary`（WNS/TNS/WHS/THS） | `report_timing` + TNS/时序分析器 | 统一记录 WNS/TNS/WHS/THS 四个数 |
| 时序检查 | `report_cdc`、`report_clock_interaction` | `check_timing`、CDC 检查 | 未约束路径 = 0、未同步 CDC = 0 |
| 位流 | `.bit`（可压缩/加密） | `.sof`（SRAM 对象文件） | 命名与校验规则统一 |
| Flash 镜像 | `.mcs` / `.bin`（`write_cfgmem`） | `.pof` / `.jic`（Convert Programming Files） | 产物清单统一格式记录 |
| 下载/固化 | Hardware Manager（JTAG / `program_hw_cfgmem`） | Programmer（JTAG / `.jic`） | 步骤化 checklist，不依赖记忆 |
| 自动化 | `vivado -mode batch -source build.tcl` | `quartus_sh -t build.tcl` | 统一入口 `scripts/build.sh`，参数区分厂家 |

> 新增厂家（如国产 FPGA 工具链）时，只在上表追加一列 + 在 `scripts/build.sh` 增加一个分支，**不新建文档**。

---

## 待补要点

### A. 目标与工具链
- [ ] 器件型号、速度等级、封装、温度等级记录模板
- [ ] 工具链与版本锁定（综合/实现/下载），版本变更需重新签核
- [ ] 工程文件是否入库的约定（结论：不入库，用脚本重建）
- [ ] 第三方 IP 版本与 license 管理

### B. 约束（已由 `01-constraints.md` 覆盖）
- [ ] 时钟约束：主时钟、生成时钟、时钟组（异步关系）、时钟不确定性
- [ ] IO 约束：管脚分配、电平标准、驱动强度、上下拉、IO 延时（input/output delay）
- [ ] 例外约束：`false_path` / `multicycle` / `max_delay` 的使用条件与书面理由（禁止用 `false_path` 掩盖真实路径）
- [ ] 跨时钟域约束：`set_clock_groups -asynchronous` 的适用范围
- [ ] 约束自审清单：漏约束（未约束路径报告）与过约束（不合理收紧）两类问题
- [ ] 约束文件组织：按功能拆分 + 顶层 include，命名与版本

### C. 综合
- [ ] 综合策略选择（面积/速度/功耗）与依据
- [ ] 综合报告必查项：资源占用（LUT/FF/BRAM/DSP）、推断结果、latch 告警、时钟结构、扇出
- [ ] 跨模块边界优化（flatten / boundary optimization）对调试的影响
- [ ] 资源超限时的处理路径（改 RTL / 改架构 / 换器件），决策记录

### D. 实现与时序收敛
- [ ] 布局布线策略与迭代记录
- [ ] 时序报告判据：WNS/TNS/WHS/THS、违例路径数、未约束路径数
- [ ] 签核门槛：WNS ≥ 0 且 WHS ≥ 0 且未约束路径 = 0（或有条件通过 + 书面接受）
- [ ] 瓶颈分类：逻辑级数 / 拥塞 / 扇出 / 时钟结构 / 约束不合理 → 对应动作（改 RTL 还是改约束）
- [ ] 改 RTL 后必须回补仿真（回到 03）再重跑实现
- [ ] 多角（corner）与时序签核条件

### E. 固件产物
- [ ] bitstream 生成、压缩与加密选项
- [ ] 启动镜像：mcs/bin 与 pof/jic 的生成流程、启动模式（Master SPI / Slave / BootROM）
- [ ] 产物命名：`<project>_<top>_<version>_<date>[_<variant>].<ext>`
- [ ] 校验：sha256 + 片上可读的 build id 寄存器
- [ ] 产物清单与归档目录结构

### F. 下载与固化
- [ ] JTAG 下载（临时验证）与 Flash 固化（交付）两条路径的步骤
- [ ] 下载前的时钟/复位/电源检查项
- [ ] 固化后的回读校验
- [ ] 版本回滚方案

### G. 交付与追溯
- [ ] 一次发布需记录的元数据：RTL commit、约束版本、工具版本与厂家、器件、时序指标、产物 sha256
- [ ] 发布说明模板
- [ ] 与 03 回归报告的关联（哪些用例在哪个固件版本上通过）

## 计划产出

| 文件 | 内容 |
|------|------|
| `01-constraints.md` | **已完成**：约束规范与自审清单 |
| `00-device-toolchain.md` | 器件与工具链记录（含差异矩阵维护） |
| `03-synthesis.md` | 综合策略与报告判读 |
| `04-timing-closure.md` | 时序收敛判据与迭代流程 |
| `05-bitstream-image.md` | 固件产物与镜像生成 |
| `06-programming.md` | 下载与固化流程 |

## 与其他部分的接口

- 约束里的时钟/复位定义必须与 02 的 `SYN-03`~`SYN-09` 一致
- 时序不收敛若判定为 RTL 结构问题，必须回到 02/03 修改并回归
- 检查项与 04 的 L3 时序检查共用报告判据
