# 02-02 模块结构、端口与声明

> 规则域：`MOD`（模块/端口/例化）、`DEC`（数据类型/位宽/数组）。
> 上级：[02 语法规范总纲](README.md)

## 规则速查

| 编号 | 级别 | 规则摘要 |
|------|------|----------|
| MOD-01 | [MUST] | 一文件一模块；模块名与文件名同为全小写；例化名 `<模块名>_inst` |
| MOD-02 | [MUST] | 模块内部固定 6 个小节，顺序不可变：例化示例 → 参数 → 信号 → 主逻辑 → 子模块/IP → 调试 |
| MOD-03 | [MUST] | 使用 Verilog-2001 ANSI 端口列表，模块体内不重复声明端口 |
| MOD-04 | [MUST] | 端口按用途/总线分组，组内按 输入 → 双向 → 输出 排序 |
| MOD-05 | [MUST] | 端口必须写全方向 + 类型 + 位宽，一行一个，注释对齐；直连管脚的端口名全大写 |
| MOD-06 | [MUST] | 位宽用参数表达，向量按 `[N-1:0]` 降序，最低位为 0 |
| MOD-07 | [MUST] | 参数通过 `#(.NAME(value))` 命名传递；禁止 `defparam`、禁止位置参数 |
| MOD-08 | [MUST] | 禁止未使用端口、禁止悬空输入、禁止空模块 |
| MOD-09 | [MUST] | 顶层模块的输出必须寄存 |
| MOD-10 | [MUST] | 三态仅允许出现在顶层；子模块内部禁止三态 |
| MOD-11 | [MUST] | 例化必须一端口一行、按名字连接、参数命名覆盖、实例名 `_inst` |
| MOD-12 | [MUST] | 同一模块的多次例化必须**统一**传参：要么全传，要么全不传 |
| MOD-13 | [REC] | 跨模块接口信号在端口处成组排列，与例化处的空行分组保持一致 |
| MOD-14 | [MUST] | 模块声明与例化：`#(`、`)`、`(`、例化名各占一行，与模块名左对齐 |
| MOD-15 | [MUST] | 模块声明后紧跟本模块的例化示例，用 `/* */` 包裹，括号内留空，行尾注频率/方向/位宽 |
| MOD-16 | [MUST] | 子模块与 IP 统一例化在 `MAIN CODE` 之后的小节；无子模块则保留标题与空行 |
| MOD-17 | [SHOULD] | 有实际意义的常数（版本号、板型、在位、灯态、电源/风扇状态、单位延时）用 `parameter` 集中定义 |
| DEC-01 | [MUST] | `wire` 与 `reg` 严格按驱动方式选择 |
| DEC-02 | [MUST] | 禁止 `real`/`time`/`realtime`；`integer` 仅用于常数边界循环 |
| DEC-03 | [MUST] | 存储阵列声明与访问方式统一，禁止跨模块直接访问 |
| DEC-04 | [MUST] | `signed` 只在需要算术语义时使用，且参与运算的各量同时声明 |
| DEC-05 | [MUST] | 赋值/比较两侧位宽显式相等，禁止隐式扩展或截断 |
| DEC-06 | [MUST] | 禁止 `trireg`/`tri0`/`tri1`/`triand`/`trior`/`wand`/`wor`/`supply0`/`supply1` |
| DEC-07 | [MUST] | 禁止在 `assign` 中写驱动强度与延时 |
| DEC-08 | [MUST] | 所有信号在"信号定义"小节集中声明，禁止随用随声明 |
| DEC-09 | [MUST] | 依赖 `` `default_nettype none `` 消除隐式线网 |
| DEC-10 | [MUST] | 声明的 `parameter`/`localparam`/`wire`/`reg` 必须被使用，不得留死声明 |


> **版式规则的位置**：`MOD-02`（模块骨架与小节顺序）、`MOD-14`（声明与例化的括号换行）、`MOD-15`（例化示例块）、`MOD-16`（子模块与 IP 置后）属于版式规则，正文已迁至 [`01-file-format/01-code-format.md`](../01-file-format/01-code-format.md)，**编号不变**。本文只保留模块结构、端口、参数、类型与位宽等与语义相关的条目。

---

## MOD-01 · 一文件一模块与命名三者关系 · [MUST]

**规则**：

| 对象 | 规则 | 示例 |
|------|------|------|
| 文件名 | 全小写，词干 = 模块名 | `usb_ctrl.v` |
| 模块名 | 全小写，与文件名词干逐字相同 | `module usb_ctrl` |
| 例化名 | 模块名 + `_inst`，多例化加 `_inst0/_inst1` | `usb_ctrl_inst` |

一个 `.v` 文件只包含一个 `module`。

```
rtl/usb_ctrl.v     →  module usb_ctrl  (...)
rtl/pkt_fifo.v     →  module pkt_fifo  (...)
rtl/pkt_fifo.v     →  pkt_fifo #(...) pkt_fifo_inst (...)
```

**三者的唯一关系**：文件名 = 模块名 = 例化名前缀，全部小写。改模块名必须同时改文件名，评审时用 `git mv` 保留历史。

**反例**：`rtl/utils.v` 内含 `crc16_gen`、`pkt_fifo`、`arb_rr` 三个模块——无法定位、无法单独复用、diff 噪音大。

**大小写唯一的例外**：模块名全小写是通则；只有**直连芯片管脚的信号**才用全大写（`LEX-24`），模块名、文件名、例化名**永远小写**。

**允许的例外**：纯声明片段（`*_defines.vh`）与纯参数包，用 `.vh` 后缀且不含 `module`。

## MOD-03 / MOD-05 · 端口写法 · [MUST]

**规则**：
- 使用 Verilog-2001 **ANSI 端口列表**，方向/类型/位宽一次写清
- 一行一个端口，禁止 `input wire a, b, c;` 合并写法
- 注释按列对齐（见 `LEX-19`），每个端口尽量给出注释
- 端口名不得与内部分信号重名
- 端口名大小写：**一般小写**；**直连芯片管脚的端口全大写**（`LEX-24`），同一模块内两种风格可以并存，用分组注释隔开
- 参数名（含 `parameter`/`localparam`）一律全大写（`LEX-08`）

```verilog
module board_top
#(
    parameter       DATA_W                  = 8,                // uppercase by LEX-08
    parameter       PORT_NUM                = 4
)
(
    // ---- pins: uppercase ----
    input   wire                            CLK_100M_P,         // pin
    input   wire                            RST_EXT_N,          // pin, active low
    output  reg     [3:0]                   LED_O,              // pin

    // ---- internal config ----
    input   wire                            cfg_en,             // not a pin

    // ---- data bus ----
    input   wire    [PORT_NUM*DATA_W - 1 : 0] din,              // per port data
    output  reg     [DATA_W - 1 : 0]        dout,               // granted data
    output  reg     [PORT_NUM - 1 : 0]      gnt,                // grant vector
    output  reg                             dout_vld            // output valid
);
```

**反例**（非 ANSI + 体内重复声明 + 合并声明）：

```verilog
module pkt_arb (clk_sys, rst_sys_n, req, din, dout);
    input  clk_sys;              // 端口声明散落体内
    input  [3:0] req;
    output [7:0] dout;           // 未声明 reg 却要 always 驱动 → 报错或推出锁存
    reg [7:0] dout;
```

## MOD-04 · 端口分组与顺序 · [MUST]

**规则**：
1. **分组**：按用途或总线分组，每组前用 `// ---- 组名 ----` 注释分隔
2. **组内顺序**：输入 → 双向（`inout`）→ 输出
3. **组间顺序**：时钟复位 → 配置/控制 → 数据通路 → 状态输出
4. 无分组或组很小的模块，直接按 输入 → 双向 → 输出 排

```verilog
    // ---- clock & reset ----
    input  wire clk_sys,
    input  wire rst_sys_n,
    // ---- cfg bus ----
    input  wire cfg_en,
    // ---- data bus ----
    input  wire [7:0] din,
    inout  wire       sda,
    output wire [7:0] dout,
```

## MOD-06 · 位宽参数化与降序 · [MUST]

**规则**：
1. 所有位宽用 `parameter` 表达，禁止在端口/声明里写字面量位宽（`[7:0]` 只允许出现在最底层的常量定义处）
2. 向量一律 `[MSB:LSB]` 降序，**LSB 为 0**
3. 禁止 `[0:7]` 升序写法（与位序习惯冲突，易与 `+:` 混淆）

```verilog
// 好
parameter DATA_W = 8;
output reg [DATA_W - 1 : 0] dout;

// 差
output reg [7:0] dout;          // 硬编码
output reg [0:7] dout;          // 升序
```

**位宽表达式的括号**：`[PORT_NUM*DATA_W - 1 : 0]` 中乘号优先级高于减号，无需括号；但参数参与逻辑运算时必须加括号，或改用中间 `localparam` 承接。

## MOD-07 / MOD-12 · 参数传递 · [MUST]

**规则**：
- 例化时**必须**用命名参数覆盖 `#(.NAME(value))`
- **禁止** `defparam`（全局生效、层次脆弱、工具支持不一）
- **禁止**位置参数 `#(32, 16)`（增删参数即错位）
- **同一模块的多次例化必须统一传参**：不能一个例化传参、另一个不传

```verilog
// 好
fifo_sync
#(
    .DATA_W                             (32),
    .DEPTH                              (16)
)
fifo_sync_inst0
(
    .clk_sys                            (clk_sys),
    .rst_sys_n                          (rst_sys_n),
    .din                                (din),
    .din_vld                            (din_vld),
    .dout                               (dout),
    .dout_vld                           (dout_vld)
);

// 差
fifo_sync #(32, 16) fifo_sync_inst0 (...);      // 位置参数（且括号与模块名同行）
defparam fifo_sync_inst0.DEPTH = 16;            // defparam
fifo_sync fifo_sync_inst1 (...);                // 同模块另一个例化不传参 → 参数不一致
```

## MOD-08 · 端口完整性 · [MUST]

**规则**：
- 不允许"声明了但内部从未使用"的端口
- 不允许例化时输入端口悬空（`.din()`）；确实不用的输入必须显式接常量并加注释
- 不允许空洞模块——除非是**明确标注**的透传/占位模块，模块头写"placeholder, ticket #xxx"
- 未使用的输出可悬空，但要在例化处加注释说明

```verilog
// 好：确有不用的输入，显式接常量 + 说明
crc16_gen crc16_gen_inst (
    .clk_sys   (clk_sys),
    .rst_sys_n (rst_sys_n),
    .din       (din),
    .din_vld   (din_vld),
    .init      (1'b0),        // no online re-init in this design
    .crc_o     (crc_o),
    .crc_vld   (crc_vld)
);
```

## MOD-09 · 顶层输出寄存 · [MUST]

**规则**：**顶层模块**送往引脚方向的输出必须来自触发器，不得组合直出。

理由：组合直出把内部逻辑级数直接压到 IO 时序预算上，跨板传输时抖动不可控。

```verilog
// 顶层：LED_O 直连引脚，按 LEX-24 全大写
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0)
        LED_O <= 4'b0;
    else
        LED_O <= led_int;      // 内部组合结果（小写）在此寄存后出引脚
end
```

**注意**：直连引脚的输出寄存器按 `LEX-24` 命名为全大写（`LED_O`），内部驱动源仍用小写（`led_int`），二者不得只差大小写（`LEX-25`）。

子模块内部不强制（避免无意义打拍开销），但跨模块送出的数据应尽量在源端寄存。

## MOD-10 · 三态约束 · [MUST]

**规则**：三态（`1'bz` / `inout` 驱动）只允许出现在**顶层模块**，用于真实外部总线（I2C、双向数据总线）。子模块内部一律"输入/输出分离 + 顶层三态合并"。

理由：FPGA 内部无三态资源，子模块中的三态会被综合成昂贵 MUX，且无法做时序分析。

```verilog
// 顶层：唯一允许写三态的地方
assign sda = sda_oe ? sda_o : 1'bz;
assign sda_i = sda;

// 子模块：只暴露 oe / o / i
i2c_master
i2c_master_inst
(
    .sda_i                              (sda_i),
    .sda_o                              (sda_o),
    .sda_oe                             (sda_oe),
    ...
);
```

## MOD-11 · 例化写法 · [MUST]

**规则**：一端口一行、按名字连接、括号内按列对齐；模块名、`#(`、`)`、例化名、`(`、`);` 六行各自独立并对齐（见 `MOD-14`）；例化区按数据流顺序排列（上游 → 下游）；同一父模块内多个例化之间空一行。

```verilog
pkt_fifo
#(
    .DATA_W                             (8),
    .DEPTH                              (512)
)
pkt_fifo_inst0
(
    .clk_sys                            (clk_sys),
    .rst_sys_n                          (rst_sys_n),

    .wr_en                              (wr_en),
    .wr_data                            (wr_data),
    .rd_en                              (rd_en),
    .rd_data                            (rd_data),

    .full                               (full),
    .empty                              (empty)
);
```

## MOD-13 · 接口分组一致性 · [REC]

**规则**：同一总线在"模块端口"与"例化处"用相同的分组顺序与空行分隔，便于上下对照。

```verilog
// 端口侧
    // ---- cfg bus ----
    input  wire       cfg_en,
    // ---- data bus ----
    input  wire [7:0] din,

// 例化侧
    // ---- cfg bus ----
    .cfg_en    (cfg_en),
    // ---- data bus ----
    .din       (din),
```

---

---

## MOD-17 · 有意义的常数用 `parameter` 集中定义 · [SHOULD]

**规则**：把带**业务含义**的常数用 `parameter`/`localparam` 定义并集中放在 `DEFINE PARAMETERS` 小节，**禁止在逻辑里散落裸数字**。典型对象：

| 类别 | 例 |
|------|-----|
| 版本与标识 | 版本号、板类型、单板在位信息 |
| 状态与指示 | LED 亮灯状态、电源状态、风扇状态 |
| 时序 | 单位延时、超时阈值、去抖拍数 |
| 规模 | 位宽、深度、通道数、地址边界 |

```verilog
// ========== DEFINE PARAMETERS ==========
    localparam      VER_MAJOR               = 8'd1;
    localparam      VER_MINOR               = 8'd4;
    localparam      BOARD_TYPE              = 4'h3;
    localparam      LED_ON                  = 1'b1;
    localparam      FAN_STAT_NORMAL         = 2'd0;
    localparam      DEBOUNCE_CNT            = 16'd20_000;       // 200us at 100MHz
```

**反例**：

```verilog
    if (board_id == 4'h3)               // 3 是什么？没有名字
        led <= 1'b1;                    // 亮还是灭？取决于板子的接法
    if (deb_cnt == 16'd20000)           // 20ms? 200us? 拍数还是时间？
```

**理由**：裸数字在评审时无法判断对错，改动时要全文件搜索同一数字。给常量起名字，等于把"这个数是什么"写进代码。

## DEC-01 · `wire` 还是 `reg` · [MUST]

**规则**（Verilog-2001 没有 `logic`，必须人工区分）：

| 驱动方式 | 声明 |
|----------|------|
| `assign` 连续赋值 | `wire` |
| 子模块输出端口连接 | `wire` |
| `always` 块内被赋值 | `reg` |
| 模块输入端口 | `wire` |
| 模块输出端口，由 `always` 驱动 | `output reg` |
| 模块输出端口，由 `assign` 驱动 | `output wire` |

```verilog
wire [7:0] sum;             // assign 驱动
reg  [7:0] acc;             // always 驱动
wire [7:0] sub_out;         // 子模块输出

assign sum = a + b;

always @(posedge clk_sys)
begin
    acc <= sum;
end
```

**常见错误**：把 `always` 里赋值的信号声明成 `wire`——综合器报错，或悄悄生成一根新线网（若未开 `default_nettype none`）。

## DEC-02 · 禁止的标量类型 · [MUST]

**规则**：
- **[BAN]** `real`、`time`、`realtime`：不可综合，位宽/精度实现相关
- **[SHOULD]** 不使用 `integer`：它是 32bit 有符号，易在比较中引入符号问题；循环变量改用 `genvar` 或定宽 `reg`。`for` 循环索引必须用 `integer` 时，限制在 `always` 内部局部使用，且不与无符号量混算

```verilog
// 好：用 genvar 做生成循环
genvar gi;
generate
    for (gi = 0; gi < PORT_NUM; gi = gi + 1) begin : G_ARB
        assign gnt[gi] = req[gi] & ~(|(req & ~(1'b1 << gi)));
    end
endgenerate

// 差
real   delay_val;
time   t_start;
integer i;                  // 在数据通路中做运算
```

## DEC-03 · 存储阵列 · [MUST]

**规则**：
- 声明格式：`reg [DATA_W-1:0] mem [0:DEPTH-1];`（深度升序从 0 开始，与地址一致；数据位宽降序）
- 只允许在同一模块内读写，禁止层次化访问（`u_ram.mem[3]`）
- 读写端口数量决定推断结构：1 读 1 写 → 简单双口；2 读 2 写 → 真双口；读改写同址需确认是否推断为块 RAM
- 大容量存储（> 1~2 Kbit 或需专用资源）用 IP 核，不靠行为推断

```verilog
localparam DEPTH = 512;
reg [7:0] mem [0:DEPTH-1];

always @(posedge clk_sys)
begin
    if (wr_en)
        mem[wr_addr] <= wr_data;
end

always @(posedge clk_sys)
begin
    if (rd_en)
        rd_data <= mem[rd_addr];   // 同步读，便于推断块 RAM
end
```

## DEC-04 · 有符号运算 · [MUST]

**规则**：`signed` 只在确实需要算术语义时使用，且**参与运算的所有量都声明 `signed`**。有符号与无符号混算时，Verilog 会把有符号量当无符号处理（比较、移位结果反直觉）。

```verilog
// 好：两侧都有符号，扩 1 位防溢出
wire signed [15:0] a_s;
wire signed [15:0] b_s;
wire signed [16:0] diff = a_s - b_s;

// 差：混算，-1 变成 65535
wire        [15:0] a_u;
wire signed [15:0] b_s;
assign flag = (a_u > b_s);
```

**移位**：逻辑右移 `>>`；有符号数保号必须用算术右移 `>>>`。

## DEC-05 · 位宽匹配 · [MUST]

**规则**：赋值、比较、拼接、端口连接的**两侧位宽必须显式相等**。不等时必须用拼接补零、`{{N{1'b0}}, x}` 或显式截取 `x[W-1:0]`，禁止依赖隐式规则。

隐式规则（最容易埋 bug 的地方）：

| 场景 | 实际行为 |
|------|----------|
| 窄 → 宽赋值 | 无符号左补 0；**有符号左补符号位** |
| 宽 → 窄赋值 | **直接截断高位，不报错** |
| 比较两侧位宽不同 | 先统一到较宽者；**若存在有符号位，可能整体转无符号** |
| 无位宽常量与宽向量运算 | 常量按 32bit 处理，结果可能扩到 32bit 后截断 |
| 拼接 `{a, b}` | 结果位宽 = 各段之和，与上下文无关；不能对拼接整体赋值 |

```verilog
// 好
wire [15:0] wide;
wire [7:0]  narrow;
assign wide   = {8'h00, narrow};             // 显式补零
assign narrow = wide[7:0];                   // 显式截取
assign flag   = (cnt == 8'd0);               // 常量位宽与比较对象一致

// 差
assign wide   = narrow;                      // 隐式扩展
assign narrow = wide;                        // 隐式截断，高位丢失无告警
assign flag   = (cnt == 0);                  // 0 是 32bit，比较被拓宽
```

## DEC-06 / DEC-07 · 禁止的线网与强度 · [MUST]

**规则**：
- **[BAN]** `trireg`（电荷存储，不可综合）、`tri0`/`tri1`（隐式下拉/上拉）、`triand`/`trior`（线与/线或）、`wand`/`wor`、`supply0`/`supply1`
- **[BAN]** `assign #delay`、`assign (strong1, pull0) x = ...`：延时与驱动强度在综合中被忽略，造成"仿真对、上板错"

```verilog
// 差
tri1  bus_a;
trireg cap_node;
assign #2 y = a & b;
assign (pull1, weak0) z = en ? 1'b1 : 1'b0;

// 好
wire bus_a;
wire y = a & b;
```

## DEC-08 · 声明位置 · [MUST]

**规则**：所有 `wire`/`reg`/`parameter`/`localparam` 集中在"参数定义"与"信号定义"两个小节，禁止"用到哪声明到哪"。Verilog-2001 **不允许**在 `always`/`begin` 块内部声明变量（那是 SystemVerilog）。

## DEC-09 · 隐式线网 · [MUST]

**规则**：每个文件必须 `` `default_nettype none ``（见 `LEX-17`）。开启后任何未声明标识符直接编译报错，这是防止"拼写错误静默成线"的唯一可靠手段。

**验证方法**：故意把某个信号名改错一个字母，编译必须失败。若仍能编译通过，说明 `default_nettype none` 未生效（或被其他文件重置）。

---

## DEC-10 · 声明必被使用 · [MUST]

**规则**：模块内声明的每一个 `parameter`、`localparam`、`wire`、`reg` 都必须被**使用**（被引用、被驱动或被赋初值）。

**理由**：
- 死声明是"改代码时删了一半"的残留，评审时看不出它是有意保留还是忘了删
- 综合器会给出 `unused` 告警，混在真实告警里降低信噪比
- 保留给"后续升级"用的信号必须注释说明（见 `MOD-08`）

```verilog
// 差
wire [7:0] dbg_cnt;             // 声明了，从未被 assign 或读取
localparam OLD_MODE = 2'b11;    // 上一版用过，本版没删

// 好：确实为后续升级保留的，加注释
// reserved for rev.B: use dbg_cnt to export error counter
// wire [7:0] dbg_cnt;
```

**检查手段**：lint 的 `UNUSED` 类告警必须清零，或在抑制注释里写明保留理由（见 `04-code-check/01-checklist.md` 的 DEC-10）。

## 附：模块骨架

可直接复制 `assets/templates/pkt_pipe.v`（可编译的示例模块），全文如下：

```verilog
// ************************************************************
// Module name      : pkt_pipe
// Version          : 1.0
// Abstract         : Two stage pipeline with valid/ready handshake
// Clock            : clk_sys 100MHz, single domain
// Reset            : rst_sys_n, async assert, sync release
// Latency          : 2 cycles from din_vld to dout_vld
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// ************************************************************
// Template notes (delete this block after copying):
//   1. Rename the file (e.g. my_mod.v) and the module (my_mod),
//      both must match and be all lowercase (MOD-01).
//   2. Keep the six sections in fixed order:
//      instance -> parameters -> signals -> main code -> debug.
//   3. Align columns as LEX-19. No begin/end for single-statement
//      if; add it for multi-statement and keep begin on the if line.
//   4. Put begin of always on its own line, aligned with always.
// ************************************************************
`timescale 1ns / 1ps
`default_nettype none

module pkt_pipe
#(
    parameter       DATA_W                  = 8,
    parameter       DEPTH                   = 16
)
(
    // ---- clock & reset ----
    input   wire                            clk_sys,            // 100MHz system clock
    input   wire                            rst_sys_n,          // async reset, active low
    // ---- input bus ----
    input   wire    [DATA_W - 1 : 0]        din,                // input data
    input   wire                            din_vld,            // input valid
    output  wire                            din_rdy,            // input ready
    // ---- output bus ----
    output  reg     [DATA_W - 1 : 0]        dout,               // output data
    output  reg                             dout_vld,           // output valid
    input   wire                            dout_rdy            // output ready
);

// ========== INSTANCE EXAMPLE ==========
    /*
    pkt_pipe
    #(
        .DATA_W                             (),
        .DEPTH                              ()
    )
    pkt_pipe_inst
    (
        .clk_sys                            (), // 100MHz
        .rst_sys_n                          (),

        .din                                (), // input [DATA_W - 1 : 0]
        .din_vld                            (), // input [0 : 0]
        .din_rdy                            (), // input [0 : 0]

        .dout                               (), // output [DATA_W - 1 : 0]
        .dout_vld                           (), // output [0 : 0]
        .dout_rdy                           ()  // input [0 : 0]
    );
    */

// ========== DEFINE PARAMETERS ==========
    localparam      CNT_W                   = 8;

// ========== DEFINE SIGNALS ==========
    reg     [DATA_W - 1 : 0]                stage_d;            // stage 1 data
    reg                                     stage_vld;          // stage 1 valid
    wire                                    stage_ce;           // stage 1 advance
    reg     [CNT_W - 1 : 0]                 pkt_cnt;            // packet counter

// ========== MAIN CODE ==========
    // stage 1 can advance when downstream accepts or stage 1 is empty
    assign stage_ce = dout_rdy | ~stage_vld;
    assign din_rdy  = stage_ce;

    // two stage pipeline, single clock, full reset coverage
    always @(posedge clk_sys or negedge rst_sys_n)
    begin
        if (rst_sys_n == 1'b0) begin
            stage_d   <= {DATA_W{1'b0}};
            stage_vld <= 1'b0;
            dout      <= {DATA_W{1'b0}};
            dout_vld  <= 1'b0;
            pkt_cnt   <= {CNT_W{1'b0}};
        end else begin
            if (stage_ce) begin
                stage_d   <= din;
                stage_vld <= din_vld & din_rdy;
            end

            if (dout_rdy | ~dout_vld) begin
                dout     <= stage_d;
                dout_vld <= stage_vld;
            end

            if (din_vld & din_rdy)
                pkt_cnt <= pkt_cnt + {{(CNT_W-1){1'b0}}, 1'b1};
        end
    end

// ========== SUB-MODULE & IP ==========
    /*  Fill this section when the module has sub-modules. Connect by name,
        one port per line, instance name = <module>_inst (LEX-07).
        NOTE: with `default_nettype none some tools require signals to be
        declared before use; if you get "undeclared", move this
        section below DEFINE SIGNALS.
    */

    fifo_sync
    #(
        .DATA_W                             (DATA_W             ),
        .DEPTH                              (DEPTH              )
    )
    fifo_sync_inst0
    (
        .clk_sys                            (clk_sys            ), // 100MHz
        .rst_sys_n                          (rst_sys_n          ),
    
        .din                                (din                ), // input [DATA_W - 1 : 0]
        .din_vld                            (din_vld            ), // input [0 : 0]
        .dout                               (stage_d            ), // output [DATA_W - 1 : 0]
        .dout_vld                           (stage_vld          )  // output [0 : 0]
    );

// ========== DEBUG ==========

endmodule

`default_nettype wire
```
