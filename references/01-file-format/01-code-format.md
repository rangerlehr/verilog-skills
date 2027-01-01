# 01-01 代码 Format 规范

> 状态：**已完成**。本文管"代码长什么样"，不管"代码做什么"。
> 上级：[01 文件格式](README.md)
> 说明：本部分的规则**沿用原有编号**（`LEX` / `MOD` 域），编号是唯一引用键；规则正文已从 02 篇迁到此处，02 篇只保留索引与指向。

## 1. 范围与分工

| 管 | 不管 |
|----|------|
| 文件内部版式：小节顺序、括号位置、缩进、对齐、空行 | 语言语法与可综合性（→ 02 各篇） |
| 注释的版式与分段（写什么、怎么排） | 命名规则（→ 02 `LEX-01`~`LEX-08`、`LEX-24`） |
| 例化示例块、子模块位置等"文件结构"约定 | 文件头（→ `README.md` §A） |

**判定口径**：一条规则若"把代码语义完全等价地换一种排法就会违规"，它就是版式规则，归本文；若"换排法不影响、改内容才影响"，它就是语法/设计规则，归 02。

## 2. 文件级版式（自顶向下）

阅读顺序：先看文件骨架（哪些小节、什么顺序），再看声明与例化的括号与对齐，最后看语句内部。本文各条也按这个顺序编排。


## MOD-02 · 模块骨架与小节顺序 · [MUST]

**规则**：模块内部固定 **6 个小节**，顺序不可变；小节标题顶格（`LEX-27`），小节之间空 1 行。

```
1.  文件头（固定格式，见 [README §A](README.md)）
2.  `timescale / `default_nettype
3.  module <模块名>
4.  #( 参数 ) ( 端口 )        <- 括号换行规则见 MOD-14
5.  // ========== INSTANCE EXAMPLE ==========    本模块的例化示例（MOD-15）
6.  // ========== DEFINE PARAMETERS ==========   localparam（无则保留标题 + 空行）
7.  // ========== DEFINE SIGNALS ==========      reg / wire / 阵列
8.  // ========== MAIN CODE ==========           assign / always / generate
9.  // ========== SUB-MODULE & IP ==========     子模块与 IP 的例化（MOD-16，无则保留标题 + 空行）
10. // ========== DEBUG ==========               综合调试用（默认留空）
11. endmodule
```

**两个小节的位置为什么这样定**：

| 小节 | 位置 | 理由 |
|------|------|------|
| `INSTANCE EXAMPLE` | 紧跟模块声明 | 读完端口就能看到"别人该怎么用我"，省去翻到文件末尾找例化；且它只是注释，不产生逻辑 |
| `SUB-MODULE & IP` | `MAIN CODE` 之后 | 子模块例化依赖本模块的信号，放在信号声明与主逻辑之后，避免"先引用后声明"；阅读顺序上也符合"先看本层逻辑、再看它组成了谁" |

**无子模块时**：保留 `SUB-MODULE & IP` 小节标题和其后 1 行空行，不得删除——小节结构固定，缺小节会让人误以为漏写。

```verilog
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
        .dout_vld                           ()  // output [0 : 0]
    );
    */

// ========== DEFINE PARAMETERS ==========
    localparam      CNT_W                   = 8;

// ========== DEFINE SIGNALS ==========
    reg     [DATA_W - 1 : 0]                stage_d;            // stage 1 data
    wire                                    stage_ce;           // stage 1 advance

// ========== MAIN CODE ==========
    assign stage_ce = dout_rdy | ~stage_vld;

// ========== SUB-MODULE & IP ==========

// ========== DEBUG ==========
```


## MOD-14 · 声明与例化的括号换行 · [MUST]

**规则**：模块声明与模块例化中，`#(`、`)`、`(`、例化名**各占一行**，并且与 `module` 关键字（例化时与模块名）**左对齐**；括号内的参数项、端口项统一缩进 4 空格；结尾 `);` 与括号同列。

**理由**：参数表与端口表都是"会被反复增删的列表"。把它们摊平成独立区块，增删一行只影响一行，diff 干净；括号与 `module` 对齐，能一眼判断"这个括号属于哪个模块"；例化名独占一行后，模块名与例化名不再挤在一起（旧写法 `mod #(...) inst (...)` 在长模块名下极难读）。

**模块声明**：

```verilog
module pkt_pipe
#(
    parameter       DATA_W                  = 8,
    parameter       DEPTH                   = 16
)
(
    // ---- clock & reset ----
    input   wire                            clk_sys,            // 100MHz system clock
    input   wire                            rst_sys_n,          // active low reset

    // ---- data bus ----
    input   wire    [DATA_W - 1 : 0]        din,                // input data
    output  reg     [DATA_W - 1 : 0]        dout,               // output data
    output  reg                             dout_vld            // output valid
);
```

**无参数、无端口时的简写**（仅限两种情况）：

```verilog
module tb_pkt_pipe();          // 无端口：可写 (); 与模块名同行
module pkt_pipe                // 有端口无参数：省略 #(...)，端口括号仍独立成行
(
    input   wire                            clk_sys,
    output  reg                             dout
);
```

**模块例化**：

```verilog
// ========== INSTANCE MODULE ==========
    pkt_pipe
    #(
        .DATA_W                             (DATA_W),
        .DEPTH                              (16)
    )
    pkt_pipe_inst
    (
        .clk_sys                            (clk_sys),
        .rst_sys_n                          (rst_sys_n),

        .din                                (din),
        .dout                               (dout),
        .dout_vld                           (dout_vld)
    );
```

要点：
1. 模块名、`#(`、`)`、例化名、`(`、`);` 六行都与所在层次缩进对齐（模块顶层时在列 0；在 `generate` 或小节内时按该层缩进）
2. 参数块与端口块内的项各自缩进 4
3. 端口之间允许用空行分组（与 `MOD-13` 对应），分组不改变列的相对位置
4. 只有 `#(...)` 与 `(...)` 两块都用"独立成行"形式，不允许一块独立、一块同行

**反例**：

```verilog
module pkt_pipe #(                     // 前括号与 module 同行
    parameter       DATA_W = 8
) (
    input   wire    clk_sys
);

pkt_pipe #(.DATA_W(8)) pkt_pipe_inst (  // 模块名、例化名、括号挤在一行
    .clk_sys (clk_sys)
);
```

---


## MOD-15 · 声明后的例化示例块 · [MUST]

**规则**：模块声明（`);` 之后）紧跟本模块的**例化示例**，写在 `/* */` 多行注释里，位于 `INSTANCE EXAMPLE` 小节下。

**示例的六条要求**：
1. 内容就是"别人例化本模块"的完整代码，**缩进与实际例化规则一致**（见 `MOD-14`：模块名、`#(`、`)`、例化名、`(` 各占一行）
2. **括号内一律留空**：`()`、`.PARAM ( )` 不填实际值——示例只表达"怎么连"，不表达"连到哪"
3. **行尾注释写三样东西**：时钟写**频率**，其余信号写**方向 + 位宽**（如 `// input [DATA_W - 1 : 0]`、`// output [0 : 0]`）
4. 端口按 `MOD-04` 的分组用空行分隔，与真实端口列表保持一致
5. `/*` 与 `*/` 缩进 4（紧跟小节注释），块后空 1 行（`LEX-28` 第 6 条）
6. 示例**不参与编译**：被 `/* */` 整体注释，改代码时不会与真实例化冲突

```verilog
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
        .din_rdy                            (), // output [0 : 0]

        .dout                               (), // output [DATA_W - 1 : 0]
        .dout_vld                           (), // output [0 : 0]
        .dout_rdy                           ()  // input [0 : 0]
    );
    */
```

**价值**：例化示例是模块的"使用说明书"。没有它，用户要么去翻本项目里的其它调用点，要么凭端口名猜连接方式；而端口注释（方向+位宽）能让他不必打开源文件就能核对位宽。

**维护要求**：端口增删、位宽参数变化时必须**同步改这个示例**——示例与真实端口不一致，比没有示例更糟。

**例外**：**testbench 不写 `INSTANCE EXAMPLE`**（tb 是顶层，不会被别人例化），也没有 `SUB-MODULE & IP`；tb 的小节结构见 `MOD-16` 末尾。


## MOD-16 · 子模块与 IP 集中置后 · [MUST]

**规则**：本模块例化的所有子模块与 IP，统一放在 `SUB-MODULE & IP` 小节（`MAIN CODE` 之后、`DEBUG` 之前），**不散落在主逻辑中间**。

**要求**：
1. 例化顺序按数据流（上游 → 下游），同一父模块内多个例化之间空 1 行
2. 每个例化的**端口行尾都要有注释**：方向 + 位宽；时钟写频率（与 `MOD-15` 同一套注释规范）
3. 端口连接括号内的取值与右括号按列对齐；行尾注释列也对齐
4. **没有子模块/IP 时**：保留小节标题 + 其后 1 行空行，不写内容

```verilog
// ========== SUB-MODULE & IP ==========
    /*  Sub-modules are instantiated here, after MAIN CODE, so that all
        signals they connect to are already declared.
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
```

**为什么不再放最前面**：例化要用到本模块的 `wire`/`reg`。若例化在信号声明之前，开启 `` `default_nettype none `` 的部分工具会报 `undeclared`（见 `pkt_pipe.v` 中的说明注释）；放在 `MAIN CODE` 之后从根上避免了这个顺序问题。

**注释的对齐**：`.port` 从第 9 列起，`(` 统一列，`)` 统一列，`//` 统一列——具体列号随最长端口名而定，同一模块内必须一致。

**testbench 的小节结构**不在本篇：tb 不被例化，没有 `INSTANCE EXAMPLE` 与 `SUB-MODULE & IP`，其小节顺序与例化位置属于仿真平台结构，正文见 [`03-sim-stimulus`](../03-sim-stimulus/README.md) 的 `TB-01`。

## 3. 语句级版式

以下三条约束"一行之内怎么排"：缩进与对齐、关键字与括号的空格、`begin/end` 的版式。


## LEX-19 · 排版 · [MUST]

| 项    | 规定                                   |
| ---- | ------------------------------------ |
| 缩进   | 4 空格/级，**禁止 Tab**（Tab 宽度随编辑器变化，破坏对齐） |
| 行宽   | ≤ 100 字符（文件头行宽另见 [README §A.5](README.md)）   |
| 每行语句 | 1 条                                  |
| 行尾   | 无空白字符                                |
| 空行   | 逻辑段落之间留 1 个空行；小节之间空一行；连续空行不超过 1      |
| 声明   | 一行一个信号，便于 diff                       |
| 列对齐  | 方向关键字、位宽、信号名、注释依次按列对齐                |
| 分隔符  | 逗号、分号**紧贴信号名**，前面不留空格                |
| 位宽   | 位宽与信号名之间用空格分开；`[msb:lsb]` 冒号两侧留空格    |

```verilog
// 好：四列对齐，逗号紧跟信号名
module pkt_arb
(
    input   wire                            clk_sys,            // system clock
    input   wire                            rst_sys_n,          // active low reset
    input   wire    [DATA_W - 1 : 0]        din,                // input data
    output  reg     [DATA_W - 1 : 0]        dout,               // output data
    output  reg                             dout_vld            // output valid
);

    // 好：声明区同样对齐
    reg     [DATA_W - 1 : 0]                stage_d;            // pipeline data
    wire    [DATA_W - 1 : 0]                din_ext;            // zero extended
```

**反例**：

```verilog
    input  [7:0]din,          // 位宽与名字之间无空格
    output reg [7:0] dout ,   // 逗号前有空格
	wire x;                   // Tab 缩进
```


## LEX-26 · 关键字与括号的空格 · [MUST]

**规则**：

1. `always` 与 `@` 之间**保留 1 个空格**：`always @(posedge clk_sys)`
2. `@` 与 `(` **紧贴**，中间不留空格：`@(posedge ...)`，不是 `@ (posedge ...)`
3. 其余带括号的关键字同样留 1 个空格：`if (`、`case (`、`for (`、`while (`、`repeat (`
4. 系统任务/函数名与 `(` 之间**不加空格**：`$display(`、`$dumpvars(`、`$finish(`
5. 用户函数调用同样紧贴：`CRC16_STEP(crc_o, din)`
6. 模块声明与例化中的 `(` 由 `MOD-14` 管（独立成行），不受本条约束

```verilog
// 好
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0)
        q <= 8'd0;
    else if (din_vld)
        q <= CRC16_STEP(q, din);
end

$display("[TB] %0t out=%h", $time, dout);

// 差
always@(posedge clk_sys)        // always 与 @ 之间缺空格
always @ (posedge clk_sys)      // @ 与 ( 之间多了空格
if(din_vld)                     // if 与 ( 之间缺空格
$display ("...")                // 系统任务与 ( 之间多了空格
```


## LEX-20 · `begin/end` 风格 · [MUST]

**规则**：

- `always` 块**必须**用 `begin/end`；`begin` **另起一行**，与 `always` 左对齐
- `if/else` 分支内**只有一条语句时不加** `begin/end`
- 分支内**有多条语句时必须加**，`begin` 与 `if ()`/`else` **同行**（`if (...) begin`），`end` 与该 `if` 左对齐
- `case` 项的 `begin` 与 `item:` 同行

```verilog
// 好：单语句不加；else if 链按层对齐
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0)
        syn_rst <= 1'b0;
    else if (a == b)
        syn_rst <= 1'b1;
    else
        syn_rst <= 1'b0;
end

// 好：多语句才加 begin/end，begin 与 if 同行
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0) begin
        cnt    <= 8'd0;
        data_o <= 8'd0;
    end else if (en) begin
        cnt    <= cnt + 8'd1;
        data_o <= din;
    end
end
```

**说明**：本条与"一律加 `begin/end`"的写法互斥，本规范采用"单语句不加"。风险点只有一个：**后续追加语句时必须同时补 `begin/end`**，评审时重点看这一点。


## 4. 注释版式

注释的"内容要求"（写什么、是否同步）在 02 篇 `LEX-14` / `LEX-15`；本节只约束"怎么排"。


## LEX-27 · 小节注释顶格 · [MUST]

**规则**：模块内的小节分隔注释（`// ========== XXX ========== `）**一律从第 1 列开始**，不随代码缩进；小节内的代码统一缩进 4 空格；小节之间空 1 行。

理由：小节注释是"地图"，作用是让人在滚动时快速定位。一旦跟着代码缩进，不同层次的小节注释会落在不同列，扫视时反而找不到。顶格后所有小节注释形成一条固定的左边界，位置感最强。

```verilog
// ========== INSTANCE MODULE ==========
    pkt_fifo
    #(
        .DATA_W                             (8)
    )
    pkt_fifo_inst
    (
        .clk_sys                            (clk_sys)
    );

// ========== DEFINE PARAMETERS ==========
    localparam      CNT_W                   = 8;

// ========== DEFINE SIGNALS ==========
    reg     [7 : 0]                         stage_d;            // stage 1 data
```

**反例**（小节注释随缩进漂移，扫视时对不齐）：

```verilog
    // ========== DEFINE SIGNALS ==========
        reg [7 : 0] stage_d;
        // ========== MAIN CODE ==========
            always @(posedge clk_sys)
```

**适用范围**：模块级小节注释（INSTANCE / DEFINE PARAMETERS / DEFINE SIGNALS / MAIN CODE / DEBUG）。普通说明性注释仍与所注释的代码同缩进（`LEX-19`）。


## LEX-28 · 多行注释用 `/* */` · [MUST]

**规则**：
1. **单行**注释（不足一行）用 `//`
2. **超过一行**的注释**必须**用 `/* ... */`，**不得**每行前面都加 `//`
3. `/*` 后面**接着写注释内容**（不要只写一个 `/*` 就换行）
4. `*/` **另起一行**，且与 `/*` **左对齐**
5. 注释内容比 `/*` **多缩进 4 格**，各内容行**左对齐**（不居中、不参差）
6. `/*` 与它所注释的代码**同缩进**；若这段注释**紧跟在小节分隔注释之后**，则 `/*` 缩进 4 格，并在 `*/` 之后**保留 1 行空行**
7. 本条**不适用于文件头**（文件头用固定格式，见 [README §A](README.md)）

```verilog
// ========== MAIN CODE ==========
    /*  This block implements the two-stage pipeline. Stage 1 holds the
        incoming beat, stage 2 drives the output register. Both stages
        advance only when the downstream is ready.
    */

    // single line comment keeps //
    assign stage_ce = dout_rdy | ~stage_vld;
```

内容行左对齐：

```verilog
    /*  AXI-Stream input stage.
        - accepts one beat per cycle
        - drops nothing when dout_rdy is low
        - latency 2 cycles
    */
```

**反例**：

```verilog
    // This block implements the two-stage pipeline
    // Stage 1 holds the incoming beat
    // Stage 2 drives the output register        <- 多行却用 // 逐行堆叠

    /* This block implements the two-stage pipeline
    Stage 1 holds the incoming beat */           <- 内容未缩进、*/ 未另起一行
```

**为什么强制 `/* */`**：七八行 `//` 会形成一根竖线，与代码块的左边界混淆，读者分不清"注释到哪结束、代码从哪开始"；`/* */` 有明确起止边框，整体搬移或调整缩进时也不容易漏行。

> 与代码风格的关系：本条的"多缩进 4 格"只约束注释内容，不改变 `LEX-19` 的代码缩进规则；`/*` 与 `*/` 的缩进跟随被注释对象。


## LEX-29 · `always` 前注释分段 · [MUST]

**规则**：`always` 块前的注释必须**分成两段**，各段独立成块，段间空 1 行：

| 段 | 内容 | 形式 |
|----|------|------|
| 第一段 | **功能说明**：这块逻辑做什么、何时动作、与上下游的关系 | 单行用 `//`，多行用 `/* */`（见 `LEX-28`） |
| 第二段 | **修改记录**：日期 + 修改人 + 原因 | 同上 |

两段**不得合并**成一段，也不得把修改记录混进功能说明的句子里。

**初次创建的块**（还没有任何修改）可以只有功能说明段；一旦该块被修改过，就必须补上独立的修改记录段。

```verilog
    /*  Packet counter. Increments on every accepted input beat, cleared
        only by reset. Wraps on overflow; the downstream never observes
        the wrapped value because it is gated by din_vld.
    */

    /*  2026-10-12  zhang  add wrap behavior
        2026-10-20  li     gate output with din_vld
    */
    always @(posedge clk_sys or negedge rst_sys_n)
    begin
        if (rst_sys_n == 1'b0)
            pkt_cnt <= {CNT_W{1'b0}};
        else if (din_vld & din_rdy)
            pkt_cnt <= pkt_cnt + {{(CNT_W-1){1'b0}}, 1'b1};
    end
```

**反例**（说明与修改记录揉在一起，事后分不清"当初怎么想"和"后来改了什么"）：

```verilog
    // packet counter, increments on accepted beat
    // 2026-10-12 zhang add wrap, 2026-10-20 li gate with din_vld
    always @(posedge clk_sys or negedge rst_sys_n)
```

**判定标准**：只看注释，能否分别回答"这块逻辑为什么存在"和"它被谁改过、为什么改"。两个问题混在一段里就算违反。


## 5. 规则编号索引

| 编号 | 级别 | 内容 | 位置 |
|------|------|------|------|
| MOD-02 | [MUST] | 模块骨架与 6 小节顺序 | §2 |
| MOD-14 | [MUST] | 声明与例化的括号换行 | §2 |
| MOD-15 | [MUST] | 声明后的例化示例块 | §2 |
| MOD-16 | [MUST] | 子模块与 IP 集中置后（tb 的对应结构见 03 的 `TB-01`） | §2 |
| LEX-19 | [MUST] | 缩进、行宽、一行一条、空行、列对齐、分隔符 | §3 |
| LEX-26 | [MUST] | 关键字与括号的空格 | §3 |
| LEX-20 | [MUST] | `begin/end` 版式 | §3 |
| LEX-27 | [MUST] | 小节注释顶格 | §4 |
| LEX-28 | [MUST] | 多行注释 `/* */` 版式 | §4 |
| LEX-29 | [MUST] | `always` 前注释分段 | §4 |

**引用方式**：评审记录、抑制注释、缺陷单直接写编号（如 `LEX-19`），不必写"见 01 篇 §3"。

## 6. 与其他部分的接口

- 文件头格式在 `README.md` §A；本文的 `MOD-02` 从"文件头之后"开始描述骨架
- 命名、声明、赋值、可综合性等语义规则仍在 02 篇；两处的编号空间是同一套，不重复定义
- 模板 `assets/templates/pkt_pipe.v` 与 `tb_pkt_pipe.v` 是本文的参考实现，二者与本文冲突时以模板为准并修订本文
