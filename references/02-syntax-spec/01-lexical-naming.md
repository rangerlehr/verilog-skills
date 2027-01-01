# 02-01 词法、标识符与命名

> 规则域：`LEX`。所有条目针对 Verilog-2001 可综合代码。  
> 上级：[02 语法规范总纲](README.md)

## 规则速查

| 编号     | 级别     | 规则摘要                                                     |
| ------ | ------ | -------------------------------------------------------- |
| LEX-01 | [MUST] | 模块名、文件名、端口、信号、变量、实例名全小写；参数、宏、函数名、PIN 直连信号全大写             |
| LEX-02 | [MUST] | 标识符只用 `a-z 0-9 _`，首字符为字母或下划线，禁止 `$`、双下划线、尾随下划线           |
| LEX-03 | [MUST] | 禁止使用 Verilog 保留字，也禁止使用 VHDL 保留字作为标识符                     |
| LEX-04 | [MUST] | 名称必须表达语义：禁拼音、禁未登记缩写、禁单字符                                 |
| LEX-05 | [MUST] | 时钟 `clk_*` 前缀，复位 `rst_*` 前缀                              |
| LEX-06 | [MUST] | 低电平有效加 `_n` 后缀；三态输出加 `_z` 后缀                             |
| LEX-07 | [MUST] | 实例名 = 模块名 + `_inst`；多次例化追加 `_inst0`、`_inst1`             |
| LEX-08 | [MUST] | `parameter` 与 `localparam` 名称必须全大写，长度 < 20 字符            |
| LEX-09 | [REC]  | 跨时钟域信号带 `_<src>2<dst>` 后缀                                |
| LEX-10 | [MUST] | 打拍信号用 `_ff1`、`_ff2`… 后缀表达拍数                              |
| LEX-11 | [MUST] | 数字字面量必须写全"位宽 + 基数"，禁止无位宽常量                               |
| LEX-12 | [MUST] | 基数格式中禁止 `?`；`x`/`z` 只能用于仿真或显式不关心场景                       |
| LEX-13 | [MUST] | 禁止转义标识符 `\xxx`，禁止字符串常量出现在可综合代码中                          |
| LEX-14 | [MUST] | 注释统一用英文；文件头另见 `01-file-format`                           |
| LEX-15 | [MUST] | 注释必须与代码同步；禁止保留被注释掉的死代码                                   |
| LEX-16 | [MUST] | 每个文件首部声明 `` `timescale ``，全工程统一                          |
| LEX-17 | [MUST] | 源文件顶部声明 `` `default_nettype none ``，文件末尾恢复               |
| LEX-18 | [MUST] | 宏全大写、带项目前缀；禁止在 `module` 内部 `` `define ``                 |
| LEX-19 | [MUST] | 缩进 4 空格；位宽、信号名、注释按列对齐；逗号分号紧贴信号名                          |
| LEX-20 | [MUST] | `if` 单语句不加 `begin/end`；多语句必须加，且与 `if()/else` 对齐          |
| LEX-21 | [BAN]  | 禁止用 `reg` / `_reg` 作为信号名后缀                               |
| LEX-22 | [MUST] | 可复用单元的所有模块名加单元名（或缩写）前缀                                   |
| LEX-23 | [REC]  | 缩写只用标准缩写表内的写法，新缩写需入表                                     |
| LEX-24 | [MUST] | 直接与 PIN 脚相连的信号（任何方向、任何位宽）全大写                             |
| LEX-25 | [BAN]  | 禁止仅靠大小写区分两个标识符                                           |
| LEX-26 | [MUST] | 关键字与括号之间留 1 个空格：`always @(`、`if (`、`case (`；`@` 与 `(` 紧贴 |
| LEX-27 | [MUST] | 小节注释 `// ===== XXX =====` 一律顶格，不随代码缩进                    |
| LEX-28 | [MUST] | 超过一行的注释必须用 `/* */`，不得每行加 `//`；内容比 `/*` 多缩进 4 |
| LEX-29 | [MUST] | `always` 前的"功能说明"与"修改记录"各自成段，不合并 |
| LEX-30 | [SHOULD] | 同一信号跨层次同名；缩写在模块内含义一致 |


> **版式规则的位置**：`LEX-19`（排版）、`LEX-20`（`begin/end`）、`LEX-26`（括号空格）、`LEX-27`（小节注释顶格）、`LEX-28`（多行注释）、`LEX-29`（`always` 前注释分段）属于版式规则，正文已迁至 [`01-file-format/01-code-format.md`](../01-file-format/01-code-format.md)，**编号不变**。本文只保留命名、字面量、注释内容要求等与语义相关的条目。

---

## LEX-01 · 大小写 · [MUST]

**规则**：

| 对象                         | 大小写                         |
| -------------------------- | --------------------------- |
| 模块名                        | 全小写（与文件名词干一致）               |
| 文件名                        | 全小写                         |
| 关键字、端口、信号、变量               | 全小写                         |
| 实例名                        | 模块名 + `_inst`（全小写，见 LEX-07） |
| `parameter`、`localparam`、宏 | 全大写                         |
| 函数名                        | 全大写                         |
| 直接连 PIN 脚的信号               | 全大写（见 LEX-24，优先于本行以上各条）     |

Verilog 大小写敏感，混用会造成"看起来同一个东西其实是两个信号"的错误。全库只有两类标识符用大写：**编译期常量（参数/宏/函数名）** 和 **直接接芯片引脚的信号**。

```verilog
// 好
module pkt_arb                   // 模块名全小写，与文件名 pkt_arb.v 一致
#(
    parameter       DATA_W              = 8,                // 参数全大写
    parameter       IDLE                = 2'b00
)
(
    input  wire                         clk_sys,
    input  wire                         rst_sys_n,
    output reg  [7:0]                   data_o
);
    localparam      CNT_W               = 8;                // localparam 同样全大写

// 差：模块名非全小写（驼峰）、参数小写、端口混大小写、括号与 module 同行
module PktArb (input wire CLK, output reg [7:0] DataO);
parameter data_w = 8;
```

## LEX-02 · 标识符字符集 · [MUST]

**规则**：只允许 `[a-z0-9_]`，首字符为字母或下划线；禁止 `$`、双下划线 `__`、连续下划线、尾随下划线。

```verilog
// 好
wire        frame_start;
reg  [15:0] crc_acc;

// 差
wire        frame$$start;   // $ 综合器保留
wire        frame__start;   // 双下划线
wire        frame_start_;   // 尾随下划线
```

## LEX-03 · 保留字 · [MUST]

**规则**：不得用 Verilog 保留字（`always`、`wire`、`reg`、`input`、`output`、`begin`、`end`、`case`、`time`、`event`、`buf`、`pull0` …）作标识符；也不得用 VHDL 保留字（`signal`、`entity`、`architecture`、`process`、`component`、`library`、`port`、`generic`、`downto`），避免混合语言流程与工具解析冲突。

```verilog
// 差
reg  [7:0] signal;      // VHDL 保留字
wire       buffer;      // 与缓冲语义混淆
reg        out;         // 易与 output 混淆

// 好
reg  [7:0] sig_a;
wire       buf_we;
reg        dout;
```

## LEX-04 / LEX-23 · 语义化命名与缩写 · [MUST] / [REC]

**规则**：

1. 名称必须能读出"是什么、干什么"，禁止拼音
2. 名称最多分三段，用 `_` 分隔，如 `tx_data_vld`
3. 长度一般 ≤ 20 字符
4. 不用数字堆砌代替含义（`data1`、`data2` 只在确实同构时可用）
5. 缩写只能用下表内的标准写法；新增缩写先入表再用

| 全称          | 缩写     | 中文   | 全称            | 缩写     | 中文                |
| ----------- | ------ | ---- | ------------- | ------ | ----------------- |
| acknowledge | `ack`  | 应答   | packet        | `pkt`  | 包（与帧同义，统一用 `pkt`） |
| address     | `addr` | 地址   | priority      | `pri`  | 优先级               |
| arbiter     | `arb`  | 仲裁   | pointer       | `ptr`  | 指针                |
| check       | `chk`  | 校验   | read enable   | `ren`  | 读使能               |
| clock       | `clk`  | 时钟   | read          | `rd`   | 读                 |
| config      | `cfg`  | 配置   | ready         | `rdy`  | 准备好               |
| control     | `ctrl` | 控制   | receive       | `rx`   | 接收                |
| count       | `cnt`  | 计数   | request       | `req`  | 请求                |
| data in     | `din`  | 数据输入 | reset         | `rst`  | 复位                |
| data out    | `dout` | 数据输出 | segment       | `seg`  | 段                 |
| decode      | `de`   | 译码   | source        | `src`  | 源                 |
| decrease    | `dec`  | 减一   | statistics    | `stat` | 统计                |
| delay       | `dly`  | 延时   | switch fabric | `sf`   | 交换结构              |
| disable     | `dis`  | 不使能  | temporary     | `tmp`  | 临时                |
| error       | `err`  | 错误   | timer         | `tmr`  | 定时器               |
| enable      | `en`   | 使能   | transmit      | `tx`   | 发送                |
| frame       | `frm`  | 帧    | valid         | `vld`  | 有效                |
| generate    | `gen`  | 生成   | write enable  | `wen`  | 写使能               |
| grant       | `gnt`  | 授权   | write         | `wr`   | 写                 |
| increase    | `inc`  | 加一   | input         | `in`   | 输入                |
| length      | `len`  | 长度   | output        | `out`  | 输出                |
| nmport      | `nm`   | 网管   |               |        |                   |

## LEX-05 / LEX-06 · 时钟、复位、极性、三态 · [MUST]

**规则**：

- 时钟统一 `clk` 前缀：单时钟域可直接叫 `clk`，多时钟域带域名 `clk_sys` / `clk_ddr` / `clk_xc`
- 复位统一 `rst` 前缀，所有复位**低电平有效**，加 `_n` 后缀：`rst_n` / `rst_sys_n`
- 低有效信号一律 `_n` 后缀（`cs_n`、`en_n`）
- 三态（高阻）输出一律 `_z` 后缀

```verilog
module bus_bridge
(
    input  wire       clk_sys,
    input  wire       rst_sys_n,   // active low
    input  wire       cs_n,        // active low chip select
    output wire [7:0] data_z       // tri-state
);
```

**反例**：`CLK`（直连内部信号却用大写，违反 LEX-01）、`clock`（前缀不符）、`reset_l`（极性后缀不统一，全工程只用 `_n`）。

**与 PIN 规则的衔接**：若该时钟/复位端口直接绑定芯片引脚，则按 `LEX-24` 全大写，语义前缀位置不变，后缀同步大写：

```verilog
input  wire CLK_100M_P;     // pin, differential clock
input  wire RST_EXT_N;      // pin, active low

wire        clk_sys = CLK_100M_P;   // internal net, lowercase, different spelling
wire        rst_sys_n;              // internal reset, generated by synchronizer
```

## LEX-07 · 实例名 · [MUST]

**规则**：实例名 = 模块名 + `_inst`；同一模块多次例化时在末尾追加两位序号 `_inst0`、`_inst1`（从 0 开始）。

```verilog
fifo_sync
#(
    .DATA_W                             (32),
    .DEPTH                              (16)
)
fifo_sync_inst0
(
    .clk_sys                            (clk_sys),
    .rst_sys_n                          (rst_sys_n)
);

fifo_sync
#(
    .DATA_W                             (32),
    .DEPTH                              (16)
)
fifo_sync_inst1
(
    .clk_sys                            (clk_sys),
    .rst_sys_n                          (rst_sys_n)
);
```

**反例**：`fifo1 u1 (...)`、`fifo fifo (...)`（实例名与模块名重名）、`reg_bank my_inst (...)`。

## LEX-08 · 参数命名 · [MUST]

**规则**：`parameter` 与 `localparam` 的**名称必须全大写**（两者无差别对待），长度 < 20 字符，`_` 分词，禁止数字结尾表示版本。

覆盖范围包括：位宽参数、深度参数、状态编码、阈值、功能开关。`localparam` 常在模块内部随手定义，是最容易写成小写的地方。

```verilog
// 好
parameter   DATA_W    = 32;
parameter   DEPTH_LOG = 4;
localparam  IDLE      = 3'b001;     // 状态编码，全大写
localparam  FRM_MAX   = 16'd1518;   // 阈值，全大写
localparam  CNT_W     = 8;

// 差
parameter   dataWidth = 32;         // 小写
localparam  idle      = 3'b001;     // 小写
localparam  frmMax    = 16'd1518;   // 驼峰，且大小写混用
parameter   VERY_LONG_PARAMETER_NAME_FOR_WIDTH = 32;   // 超长
```

**注意**：参数全大写后，其**取值**不要写成裸数字的"看起来像参数"的形式——取值遵循 `LEX-11` 的位宽加基数规则（`16'd1518`，不是 `1518`）。

**放宽说明**：若参数名与缩写表冲突（如 `len` 应为 `LEN`），一律以全大写为准，缩写表只约束信号名的词干选择。

## LEX-09 / LEX-10 · 后缀约定 · [REC] / [MUST]

| 后缀/前缀                            | 含义                                                           | 级别                 |
| -------------------------------- | ------------------------------------------------------------ | ------------------ |
| `_ff1`、`_ff2`                    | **无条件寄存**的拍数：`data_in` → 寄存一拍 `data_in_ff1`，两拍 `data_in_ff2` | [MUST]（要打拍就必须按此命名） |
| `_<src>2<dst>`                   | 跨时钟域信号，如 `data_axi2sys`                                      | [REC]              |
| `_en` / `_vld` / `_rdy` / `_nxt` | 使能 / 有效 / 准备好 / 次态值                                          | [REC]              |

```verilog
// 好：两级同步器，命名直接表达拍数
reg [1:0] mg_sig_ff2;
always @(posedge clk_dst or negedge rst_dst_n)
begin
    if (rst_dst_n == 1'b0) begin
        mg_sig_ff2 <= 2'b00;
    end else begin
        mg_sig_ff2 <= {mg_sig_ff2[0], sig_src};
    end
end
wire sig_dst = mg_sig_ff2[1];
```

**不要用后缀表达位宽**（`data8`、`bus32`）：位宽由参数与声明表达，改名时位宽不一定变。

## LEX-11 / LEX-12 · 数字字面量 · [MUST]

**规则**：

1. 一律写 `<位宽>'<基数><数值>`，位宽与目标信号宽度匹配
2. 基数只用 `b`/`h`/`d`
3. 禁止无位宽常量（`'d10`、`'hFF`），禁止 `?` 出现在基数格式中
4. 十六进制用于位模式/掩码，十进制用于计数与比较

```verilog
localparam [7:0]  SYNC_WORD = 8'h5A;      // 好
localparam [15:0] PKT_MAX   = 16'd1500;   // 好

// 差
assign flag = data == 'hFF;      // 无位宽
localparam C = 4'b1?01;          // 含 ?
localparam D = 8'd300;           // 溢出：300 > 255
```

**位宽匹配与扩展**见 `DEC-05`：扩位用拼接补零，不依赖隐式规则。

```verilog
wire [15:0] ext = {8'h00, data8};   // 好
wire [15:0] bad = data8;            // 隐式扩展，违反 DEC-05
```

## LEX-13 · 转义标识符与字符串 · [MUST]

**规则**：禁止 `\escaped_name`；可综合代码中不得出现字符串常量（`parameter string` 属 SystemVerilog）。字符串只允许在仿真代码与 `` `ifdef SIMULATION `` 分支中。

## LEX-14 / LEX-15 · 注释 · [MUST]

**规则**：

- **注释一律用英文**（文件头同样，格式见 `01-file-format`）
- 每个模块必须有模块头注释：功能、时钟域、复位策略、延迟/吞吐
- 每个 `always` 块前必须有说明本块意图的注释；有变更时把修改记录写在注释里
- 注释要写清被说明对象的关键属性：信号的作用、频率、占空比、高低电平宽度、位宽与方向；引脚要写方向与位宽
- 注释分段要求见 `LEX-28`（多行注释格式）与 `LEX-29`（说明段与修改记录段分开）
- 关键判决点（状态含义、魔数来源、非直觉时序）必须有行内注释
- 注释说明"为什么"和"这段在做什么"，不重复代码字面意思
- 修改代码必须同步修改注释；被注释掉的代码必须删除（版本控制即历史）
- 不在代码行尾堆长句说明，段落注释写在块的上方

```verilog
// =============================================================================
// Module : crc16_gen
// Abstract: CRC-16/CCITT generator for AXI-Stream payload
// Clock   : clk_sys (100MHz), single domain
// Reset   : rst_sys_n, async assert / sync de-assert, active low
// Latency : 3 cycles from first byte to crc_vld
// Note    : poly 0x1021, init 0xFFFF, no bit reversal (per protocol)
// =============================================================================
```

## LEX-16 / LEX-17 · 编译指令 · [MUST]

**规则**：

- 每个 `.v` 文件声明 `` `timescale 1ns / 1ps ``（全工程同一组值）
- RTL 文件加 `` `default_nettype none ``，`endmodule` 之后恢复 `` `default_nettype wire ``；testbench 可不加（常有隐式连接）
- **位置**：编译指令写在**文件头之后**（文件头的 `*` 边框是文件第 1 行，见 `01-file-format` §A.4），指令行紧接文件头、中间不留空行；指令与 `module` 声明之间**空 1 行**

`default_nettype none` 能把"拼错的信号名"从"静默生成一根 1bit 隐式线网"变成**编译错误**——性价比最高的一条防御规则。

```verilog
// ************************************************************
// Module name      : crc16_gen
// Version          : 1.0
// Abstract         : CRC-16/CCITT for AXI-Stream payload
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// ************************************************************
`timescale 1ns / 1ps
`default_nettype none

module crc16_gen
(
    input  wire        clk_sys,
    input  wire        rst_sys_n,
    input  wire [7:0]  din,
    input  wire        din_vld,
    output reg  [15:0] crc_o,
    output reg         crc_vld
);

    // 若把 din_vld 误写成 din_vldd，此处直接编译报错
    always @(posedge clk_sys or negedge rst_sys_n)
    begin
        if (rst_sys_n == 1'b0) begin
            crc_o   <= 16'hFFFF;
            crc_vld <= 1'b0;
        end else if (din_vld) begin
            crc_o   <= CRC16_STEP(crc_o, din);
            crc_vld <= 1'b1;
        end else begin
            crc_vld <= 1'b0;
        end
    end

endmodule

`default_nettype wire
```


## LEX-18 · 宏 · [MUST]

**规则**：

- 宏名全大写 + 项目前缀：`PKT_MAX_LEN`
- 只在专门的 `*_defines.vh` 中集中定义，禁止在 `module` 内部 `` `define ``
- 用 `` `ifndef `` 守卫防重复包含；`include` 层级不超过 1 层
- **优先用参数**：模块内可配置量必须用 `parameter`/`localparam`，宏只用于跨模块的编译期开关与全局常量

```verilog
// pkt_defines.vh
`ifndef PKT_DEFINES_VH
`define PKT_DEFINES_VH

`define PKT_MAX_LEN     16'd1500
`define PKT_HDR_BYTES   8

`endif // PKT_DEFINES_VH
```

## LEX-21 · 禁止 `reg` 后缀 · [BAN]

**规则**：信号名不得以 `reg` 结尾或使用 `_reg` 作后缀。

理由：综合工具会自动给寄存器加 `_reg` 后缀，若源码已带 `_reg`，网表里会出现 `xx_reg_reg`，波形与报告中无法区分原始设计层次。

```verilog
// 差
reg  [7:0] data_reg;    // 网表中变 data_reg_reg
reg        myreg;

// 好
reg  [7:0] data_q;      // 或用语义名 data_hold / data_stage
reg        acc;
```

## LEX-22 · 单元名前缀 · [MUST]

**规则**：可复用单元（IP、子系统）内部的所有模块名统一加单元名或缩写前缀，避免多单元集成时模块名冲突。

属于 `usb` 单元的模块名：`usb_ctrl`、`usb_tx_fifo`、`usb_rx_fifo`（文件名分别为 `usb_ctrl.v`、`usb_tx_fifo.v`、`usb_rx_fifo.v`）

属于 `ddr` 单元的模块名：`ddr_init`、`ddr_arb`

**说明**：顶层集成模块与纯胶合逻辑可不加前缀，但需在模块头注释里注明所属层次。

## LEX-24 · PIN 直连信号全大写 · [MUST]

**规则**：顶层端口中**直接绑定到芯片管脚**的信号，无论方向（`input`/`output`/`inout`）、无论位宽（1bit 或向量），名称**一律全大写**。

理由：管脚名要与原理图、PCB 网络名、约束文件（XDC/QSF）逐字对应。这些外部文件普遍用大写网络名，RTL 端口与之一致，才能做机械比对；一旦出现大小写差异，约束绑定失败或绑错引脚，往往要到上板才暴露，且报错信息指向不明。

**细则**：

1. 后缀同步大写：低有效 `_N`，三态 `_Z`（对应 `LEX-06` 的小写形式）
2. 语义前缀位置不变，只改大小写：`CLK_100M`、`RST_EXT_N`、`DDR_DQ`
3. 向量位宽仍按 `MOD-06` 参数化降序，名称大写、位宽表达式不变
4. 进入内部逻辑后**另起小写名**，且新名与 PIN 名不得只差大小写（见 `LEX-25`）

```verilog
module board_top
(
    // ---- pins: all uppercase ----
    input   wire                        CLK_100M_P,        // differential clock p
    input   wire                        RST_EXT_N,         // active low
    input   wire    [3:0]               KEY_N,             // active low keys
    output  reg     [3:0]               LED_O,             // led outputs
    inout   wire                        SDA,               // i2c data
    output  wire    [15:0]              DDR_DQ,            // ddr data bus
    // ---- internal ----
    input   wire                        cfg_en             // not a pin
);

    // pin -> internal, spelling differs beyond case
    wire            clk_sys  = CLK_100M_P;
    wire            rst_sys_n;                              // from reset synchronizer
    wire    [3:0]   key_n    = KEY_N;
```

**反例**：

```verilog
output reg  [3:0] led_o;        // 直连 PIN 却用小写
input  wire       rst_ext_n;    // 直连 PIN 却用小写
output reg  [3:0] Led_O;        // 驼峰，既非全大写也非全小写
```

**与其他规则的关系**：本条的优先级高于 `LEX-01`（"端口全小写"）与 `LEX-05`（"`clk_`/`rst_` 前缀小写"）——凡是直连管脚的信号按本条处理，其余端口仍按小写规则。

**判定口径**：以"是否在约束文件里被绑定到物理管脚"为准，不以"是否在顶层"为准。顶层里未引出的调试信号仍按小写。

## LEX-25 · 禁止仅靠大小写区分标识符 · [BAN]

**规则**：不得让两个标识符**只有大小写不同**（如 `CLK_SYS` 与 `clk_sys` 并存、`data` 与 `Data` 并存）。

理由：

- Verilog 大小写敏感，编译能过，但人眼无法区分，评审时看不出来
- 脚本、正则、grep 统计信号时会把两者混为一谈
- 波形窗口、综合报告、时序报告中两者排列相邻，极易看错
- 多数 lint 工具会报 case-only difference 告警

```verilog
// 差：两个信号只差大小写
input  wire CLK_SYS;
wire        clk_sys = CLK_SYS;      // 仅大小写不同

// 好：拼写本身就不同
input  wire CLK_100M_P;
wire        clk_sys = CLK_100M_P;
```

**自检**：把本模块所有标识符转成小写后做去重，若数量减少，说明存在仅靠大小写区分的两个名字。

## LEX-30 · 跨层次命名一致性 · [SHOULD]

**规则**：
1. **同一信号在不同层次保持同名**：`din_vld` 从顶层穿到子模块，各层都叫 `din_vld`，不要上层 `din_vld`、下层 `din_valid` 或 `i_vld`
2. **缩写含义在模块内保持一致**：`cnt` 在本模块内只表示 count，不要一处 count、另一处 content
3. 必须改名时（跨时钟域、位宽变化），改名要能看出对应关系：`din_vld` → `din_vld_ff1`、`data_axi2sys`

```verilog
// 好：三层同名
// top     : .din_vld (din_vld)
// sub     : input wire din_vld
// sub-sub : .din_vld (din_vld)

// 差：一层一个名字，追一路信号要改三次名
// top     : .din_vld (din_vld)
// sub     : input wire din_valid
// sub-sub : input wire i_vld
```

**理由**：跨层次改名是"追信号"最大的时间开销来源——用波形反查、用 grep 找驱动源、写约束时都要多绕一层。
