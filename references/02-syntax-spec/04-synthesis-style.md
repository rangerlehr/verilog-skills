# 02-04 可综合性设计与结构规范

> 规则域：`SYN`（组合/时序/复位/时钟/状态机/存储/CDC/流水线）。
> 上级：[02 语法规范总纲](README.md)

## 规则速查

| 编号 | 级别 | 规则摘要 |
|------|------|----------|
| SYN-01 | [MUST] | 组合逻辑统一用 `always @*` + 块首默认赋值 |
| SYN-02 | [MUST] | 时序逻辑统一用单时钟单边沿 + 全非阻塞 + 完整复位分支 |
| SYN-03 | [MUST] | 全设计使用**异步复位、同步释放**；复位低电平有效 |
| SYN-04 | [MUST] | 每个寄存器都必须有确定的复位值，复位值显式写出 |
| SYN-05 | [MUST] | 复位极性全工程统一（低有效 `rst_n`），不得混用 |
| SYN-06 | [BAN] | 禁止用组合逻辑产生时钟；时钟只能来自端口或 PLL/MMCM |
| SYN-07 | [BAN] | 禁止门控时钟；用"时钟使能 + `if`"代替 |
| SYN-08 | [BAN] | 禁止把时钟当数据；禁止用向量定义一组时钟 |
| SYN-09 | [MUST] | 顶层必须能直接看到所有时钟；时钟/复位路径禁止插 buffer |
| SYN-10 | [MUST] | 状态机"状态寄存器 + 次态组合 + 输出"分段；状态用 `localparam` 编码 |
| SYN-11 | [MUST] | 状态机必须有 `default` 回安全态；输出不得有组合毛刺 |
| SYN-12 | [MUST] | 组合逻辑不得推断出锁存器；出现即视为缺陷 |
| SYN-13 | [MUST] | 存储器用标准推断模板或 IP；禁止跨模块访问 |
| SYN-14 | [MUST] | 乘法/除法/大位宽运算走 DSP 推断模板或 IP |
| SYN-15 | [SHOULD] | 关键路径控制组合级数，高扇出信号复制寄存器 |
| SYN-16 | [MUST] | 单比特跨时钟域用两级同步器；多比特用握手/异步 FIFO/格雷码 |
| SYN-17 | [BAN] | 禁止异步反馈环路 |
| SYN-18 | [MUST] | 提交前完成"可综合性自查表"（见文末） |
| SYN-19 | [MUST] | 复杂电路的组合逻辑与时序逻辑分到独立的 `always` 描述 |
| SYN-20 | [MUST] | 同一模块只用时钟的同一个沿；必须用双沿时分两个模块实现 |
| SYN-21 | [MUST] | 同一寄存器的异步复位与异步置位不得同时有效 |
| SYN-22 | [MUST] | 内部不得驱动 `input`；不得有未驱动源的信号与未被驱动的输出端口 |

---

## SYN-01 · 组合逻辑模板 · [MUST]

**规则**：`always @*` + **块首默认赋值** + 全分支覆盖。默认赋值是"零成本防 Latch"的手段：即使某个分支漏写，也不会推出锁存器。

```verilog
// 标准模板
always @*
begin
    y   = 8'd0;           // default: covers all paths
    vld = 1'b0;
    case (sel)
        2'd0: begin y = a; vld = 1'b1; end
        2'd1: begin y = b; vld = 1'b1; end
        2'd2: begin y = c; vld = 1'b1; end
        default: begin y = 8'd0; vld = 1'b0; end
    endcase
end
```

简单逻辑优先用 `assign`：

```verilog
assign y     = sel[0] ? b : a;
assign empty = (wr_ptr == rd_ptr);
```

**取舍**：条件 ≤ 2 层且无优先级 → `assign`；有优先级、多分支、需要默认值兜底 → `always @*`。

## SYN-02 · 时序逻辑模板 · [MUST]

**规则**：所有触发器统一由**一个时钟、一个边沿**驱动，全部 `<=`，复位分支在最前。

```verilog
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0) begin
        // every register assigned in this block must be reset here
        cnt      <= 8'd0;
        data_o   <= 8'd0;
        data_vld <= 1'b0;
    end else begin
        cnt      <= cnt + 8'd1;
        data_o   <= data_in;
        data_vld <= data_in_vld;
    end
end
```

**必须检查两点**：
1. 复位分支是否覆盖本块中**所有**被赋值的信号？漏一个就是"部分寄存器无复位"，上电状态不确定。
2. 是否出现"同一信号在多个 `always` 中被赋值"（多驱动，见 `STM-20`）？

## SYN-03 / SYN-04 / SYN-05 · 复位策略 · [MUST]

**规则**：全设计采用**异步复位、同步释放**（async assert / sync de-assert）。复位到来立即生效（不受时钟是否运行影响），释放沿与时钟对齐（避免撤销瞬间的亚稳态）。所有复位**低电平有效**。

```verilog
// 复位同步器：每个时钟域一份，放在该域顶层
reg rst_sync_d0;
reg rst_sync_d1;

always @(posedge clk_sys or negedge rst_ext_n)
begin
    if (rst_ext_n == 1'b0) begin
        rst_sync_d0 <= 1'b0;
        rst_sync_d1 <= 1'b0;
    end else begin
        rst_sync_d0 <= 1'b1;
        rst_sync_d1 <= rst_sync_d0;
    end
end

wire rst_sys_n = rst_sync_d1;   // the only reset used inside this domain
```

**禁止**：
- 同一设计内"部分模块异步复位、部分同步复位"且无书面说明
- 复位极性混用（`rst_n` 与 `rst` 并存于同一层次）
- 复位由组合逻辑产生（`assign rst_n = a & b;`）—— 违反 `SYN-09`
- 复位值写成 `x` 或省略

**放宽说明**：纯同步复位在某些低功耗/门控流程中仍有使用场景（可被工具自动转成异步复位）。若项目采用纯同步复位，必须：① 全设计统一（不得与异步混用）；② 复位释放本身与时钟同步；③ 在模块头注释注明"sync reset"。

**复位值选择原则**：选"安全态"——不产生对外副作用的态（`vld=0`、`oen=0`、计数器归零、状态回 IDLE）。不要用复位值表达业务初值（如把带宽配置写进复位值），配置值应由参数或配置寄存器给出。

## SYN-06 / SYN-07 / SYN-08 · 时钟 · [BAN]

| 禁止 | 反例 | 正确做法 |
|------|------|----------|
| 逻辑产生时钟 | `assign clk_div = clk & en;`<br>`always @(posedge clk) clk_div <= ~clk_div;` 后当时钟用 | 时钟只来自端口或 PLL/MMCM 输出；分频若必须，产生**使能脉冲**而非时钟 |
| 门控时钟 | `assign gclk = clk & clk_en;`<br>`always @(posedge gclk)` | `always @(posedge clk)` + 块内 `if (clk_en)` |
| 时钟当数据 | `assign data = clk;`<br>`shift_reg <= {shift_reg[6:0], clk};` | 需要"时钟计数"就用时钟派生使能，不采样时钟 |
| 时钟做成向量 | `input wire [3:0] clk_bus;` | 每个时钟一根独立端口，命名带域名 |
| 时钟路径插 buffer | 手写 `BUFG`/`BUFT`/时钟控制块（除架构明确要求） | 交给工具自动插入，必要时用约束与属性控制 |

**分频/倍频的唯一合规路径**：
1. 用 PLL/MMCM 生成所需频率（首选）
2. 只需"降速运行"时，用时钟使能 `clk_en` 脉冲，逻辑仍跑在原时钟上

```verilog
// good: divide by producing an enable, not a clock
reg [5:0] div_cnt;
wire      tick_1m = (div_cnt == 6'd49);

always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0)
        div_cnt <= 6'd0;
    else if (div_cnt == 6'd49)
        div_cnt <= 6'd0;
    else
        div_cnt <= div_cnt + 6'd1;
end

// downstream logic uses the enable, clock stays clk_sys
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0)
        slow_cnt <= 8'd0;
    else if (tick_1m)
        slow_cnt <= slow_cnt + 8'd1;
end
```

> 确因功耗必须门控时钟（大面积 IP 休眠）时，必须用工具提供的时钟门控单元/门控原语，并在约束中定义生成时钟、通过时钟检查工具确认。

### 厂商差异

| 特性 | Vivado | Quartus | 通用做法 |
|------|--------|---------|----------|
| 时钟生成 | MMCM / PLL（Clocking Wizard） | PLL（ALTPLL / IOPLL） | 用 IP 生成，RTL 里不写分频器当时钟 |
| 全局时钟缓冲 | `BUFG`/`BUFH`（通常由工具自动插入） | 全局时钟网络（由工具自动分配） | 不手写，交给工具 |
| 时钟门控单元 | `BUFGCE` | 时钟控制块（ALTCLKCTRL） | 优先用时钟使能；必须门控时用原语并加约束 |
| 时钟交互约束 | `create_clock` + `set_clock_groups -asynchronous` | `create_clock` + `set_clock_groups` | 1 个时钟域 1 条约束，跨域显式声明异步 |

**差异写法约定**：厂商相关内容只出现在"厂商差异"表格里，不得写进正文规则；新增厂家时追加一列，不新建文件。

## SYN-09 · 时钟复位可见性与路径 · [MUST]

**规则**：
- 所有时钟在**顶层端口列表**中可见，便于写约束与做时钟检查；不允许"藏在子模块从数据口进来"的时钟
- 时钟网络与复位网络上不得手工插入 buffer，交由工具与约束决定
- 复位路径不得门控（`assign rst_n = rst_ext_n & cfg_en;` 禁止）

## SYN-10 / SYN-11 · 状态机 · [MUST]

**规则**：
1. **三段式**：状态寄存器（时序）+ 次态逻辑（组合）+ 输出逻辑（时序优先）
2. **时序部分与组合部分必须分开**，不得写在一个 `always` 里
3. 状态编码用 `localparam`，不写裸数字；状态名带 `S_` 前缀
4. 每个 `case` 都有 `default: next_state = S_IDLE;`
5. 输出尽量寄存（消毛刺、改善时序）；组合输出必须只依赖当前状态（Moore）或状态+输入的完整覆盖（Mealy）
6. 状态机内不做复杂运算（乘法、多级比较），运算放到状态机外

**为什么用 `localparam` 而不是 `parameter` 定义状态**：`parameter` 可被上层例化时覆盖，状态编码一旦被外部改写，波形、约束、调试断点全部失效。状态编码属于模块内部实现，必须不可覆盖。这是对"状态用 `parameter` 声明"这一旧写法的覆盖。

```verilog
localparam S_IDLE = 3'b001;
localparam S_REQ  = 3'b010;
localparam S_WAIT = 3'b100;

reg  [2:0] state;
reg  [2:0] next_state;

// (1) state register
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0)
        state <= S_IDLE;
    else
        state <= next_state;
end

// (2) next state logic
always @*
begin
    next_state = state;
    case (state)
        S_IDLE: if (start) next_state = S_REQ;
        S_REQ : if (ack)   next_state = S_WAIT;
        S_WAIT: if (done)  next_state = S_IDLE;
        default:           next_state = S_IDLE;
    endcase
end

// (3) registered output
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0) begin
        req_o  <= 1'b0;
        done_o <= 1'b0;
    end else begin
        req_o  <= (next_state == S_REQ);
        done_o <= (state == S_WAIT) && done;
    end
end
```

**编码选择**：

| 编码 | 适用 | 说明 |
|------|------|------|
| 二进制 | 状态数多、资源敏感 | 次态逻辑深，速度一般 |
| 独热（one-hot） | FPGA 首选，状态数 ≤ 16 | 次态逻辑浅、速度快 |
| 格雷码 | 状态按固定顺序循环 | 相邻状态只变 1 bit，降翻转功耗 |

> 手写 `localparam` 编码（而非依赖工具自动编码）是为了让波形与代码一一对应——调试时看 `state == 3'b010` 比看十进制 2 快得多。

## SYN-12 · 消除 Latch · [MUST]

**Latch 产生的唯一原因**：组合逻辑中**某条路径没有给某个信号赋值**，工具只能用锁存器"保持上次值"。

| 原因 | 例子 | 修复 |
|------|------|------|
| `if` 缺 `else` | `if (en) y = a;` | 加 `else y = 8'd0;` 或块首默认赋值 |
| `case` 缺 `default` | `case(sel) 2'd0: y=a; endcase` | 加 `default: y = 8'd0;` |
| 敏感列表不全 | 手写 `always @(a)` 却用了 `b` | 改用 `always @*` |
| 一个信号只在部分分支赋值 | 多分支漏写 | 块首默认赋值 |

**检查手段**：综合报告里 "inferred latch" 告警必须为零。这是**功能性缺陷**（Latch 无法做静态时序分析、对毛刺敏感、不可移植），不是"可选优化"。

```verilog
// bad: when en==0, y keeps its value -> 1-bit latch inferred
always @*
begin
    if (en) begin
        y = a;
    end
end

// good
always @*
begin
    y = 8'd0;
    if (en) y = a;
end
```

## SYN-13 · 存储器推断 · [MUST]

**规则**：只用下列标准模板之一。

```verilog
// (1) single port RAM: sync write, sync read
always @(posedge clk_sys)
begin
    if (we)
        mem[addr] <= din;
    dout <= mem[addr];
end

// (2) simple dual port RAM: one write, one read
always @(posedge clk_sys)
begin
    if (we)
        mem[waddr] <= din;
end

always @(posedge clk_sys)
begin
    dout <= mem[raddr];
end

// (3) ROM: case table or IP init file, never initial
always @*
begin
    case (addr)
        8'd0:    rom_d = 16'h1234;
        8'd1:    rom_d = 16'h5678;
        default: rom_d = 16'h0000;
    endcase
end
```

**注意**：
- 异步读（`assign dout = mem[addr];`）会推断成分布式 RAM（LUTRAM），容量大时资源爆炸
- 需要"读改写同址"或"写穿（write-through）"时，行为推断不可靠，必须用 IP
- 存储器不要跨模块访问，不要多处写同一个 `mem`

### 厂商差异

| 特性 | Vivado | Quartus | 通用做法 |
|------|--------|---------|----------|
| 强制块 RAM | `(* ram_style = "block" *)` | `(* ramstyle = "M9K" *)` 或 `"M10K"` | 先用标准模板推断，仅在推断不符预期时加属性 |
| 强制分布式 RAM | `(* ram_style = "distributed" *)` | `(* ramstyle = "logic" *)` | 小容量（< 512bit）时才考虑 |
| ROM/初始化文件 | `.coe` | `.mif` | 由 IP 指定，不写 RTL 初值 |
| FIFO | FIFO Generator | FIFO IP（SCFIFO/DCFIFO） | 深度 > 16 或跨时钟域时用 IP |

## SYN-14 · 运算资源 · [MUST]

| 运算 | 规则 |
|------|------|
| 乘法 | 位宽 ≤ 18×18 可直接 `*`（推断 DSP）；更大位宽用 IP 或多周期拆分 |
| 除法/取模 | 除数非常数时必须用 IP（见 `EXP-07`） |
| 加法树 | 多输入求和控制层级（括号分组或流水线），避免一条长链 |
| 移位 | 常数移位自由使用；变长移位评估后再用（见 `EXP-03`） |
| 浮点 | 不在 RTL 手写，用浮点 IP |

**乘法位宽提醒**：`a[17:0] * b[17:0]` 完整结果是 36bit，但 Verilog 乘法结果位宽取两操作数较大者（18bit）。必须显式扩位：

```verilog
wire [35:0] prod = a_ext * b_ext;    // a_ext/b_ext already 36-bit
```

**放宽说明**：早期流程要求"用 IP 生成乘法器"。现在 ≤ 18×18 直接写 `*` 让工具推断 DSP 更可控（IP 反而增加层次与维护成本）。超出该位宽、或需要特定流水级数时才用 IP。

## SYN-15 · 时序友好写法 · [SHOULD]

**规则**：
1. 单条组合路径的 LUT 级数控制在 8~10 级以内（约 100~200MHz 量级）；超过则插流水线
2. 高扇出信号（复位、使能、模式配置位）超过约 1000 负载时，用复制寄存器分组驱动
3. 大位宽比较（32bit 以上 `==`/`<`）放在流水线中，不放在状态跳转条件里
4. 避免组合环与长进位链（多位加法链、大计数器比较）

```verilog
// high fanout enable: replicate per domain
reg cfg_en_sys;
reg cfg_en_axi;
reg cfg_en_ddr;

always @(posedge clk_sys)
begin
    cfg_en_sys <= cfg_en;
    cfg_en_axi <= cfg_en;
    cfg_en_ddr <= cfg_en;
end
```

> 是否真要手工复制，以时序报告的实际扇出与延迟为准，不要盲目加。

## SYN-16 · 跨时钟域（CDC） · [MUST]

### 单比特：两级同步器

```verilog
// destination clock clk_dst, async input sig_src
reg [1:0] sig_sync;

always @(posedge clk_dst or negedge rst_dst_n)
begin
    if (rst_dst_n == 1'b0)
        sig_sync <= 2'b00;
    else
        sig_sync <= {sig_sync[0], sig_src};
end

wire sig_dst = sig_sync[1];
```

**必须满足**：
- 同步器两级触发器之间不得插入任何逻辑
- 被同步信号在源域必须是**寄存器输出**（不能是组合/毛刺信号）
- 脉冲跨域必须先展宽到目的域能采到的宽度（≥ 1.5 个目的时钟周期），或用脉冲同步器（toggle 法）

### 多比特：禁止直接同步

多比特各位到达时间不同，直接两级同步会得到"半新半旧"的非法组合。

| 场景 | 正确方案 |
|------|----------|
| 连续变化的数据总线 | 异步 FIFO（首选） |
| 偶发的配置/命令字 | 握手：源域置 `req` → 目的域采到后回 `ack` → 源域撤 `req` |
| 计数器（如指针） | 格雷码 + 两级同步（相邻只变 1 bit） |
| 需要"某时刻快照" | 双缓冲 + toggle 握手 |

## SYN-17 · 禁止异步反馈环 · [BAN]

**规则**：不允许"组合输出反馈到自身输入"，也不允许"跨时钟域异步信号未经同步就反馈回源域"。

```verilog
// bad: combinational loop
assign a = b & c;
assign c = a | d;

// bad: async feedback without synchronizer
assign ack_back = ack_src;
```

**正确做法**：跨域往返必须"同步 + 状态机保证只有一方驱动"。

## SYN-18 · 可综合性自查表 · [MUST]

提交前逐条打勾，任一条为"否"即不得提交。

| # | 检查项 | 判据 |
|---|--------|------|
| 1 | 无 `initial`、无上电初始化 | grep `initial`、`reg .*= *[01]` |
| 2 | 无 `#延时`、无 `wait`、无 `force` | grep `#`、`wait`、`force` |
| 3 | 无 `===`/`!==` | grep `===` |
| 4 | 无系统函数 | grep `\$` |
| 5 | 每个 `always` 单时钟单边沿 | 人工 + lint |
| 6 | 时序全 `<=`、组合全 `=`、无混用 | lint 规则 |
| 7 | 无 Latch 推断 | 综合报告 latch 告警 = 0 |
| 8 | 所有寄存器有复位值 | 人工逐块核对 |
| 9 | 位宽全匹配 | lint 位宽告警 = 0 |
| 10 | 无多驱动、无块内重复赋值 | elaborate / lint 无 multi-driver 告警 |
| 11 | 时钟/复位只来自端口或 PLL | 人工 + 时钟报告 |
| 12 | CDC 路径全部有同步器 | CDC 检查报告 = 0 未同步 |
| 13 | 顶层输出已寄存 | 人工 |
| 14 | 无未使用端口、无悬空输入 | lint UNUSED 告警 |
| 15 | 状态机有 `default`、状态用 `localparam` | 人工 |

对应检查项与门禁见 `04-code-check/01-checklist.md`（第八、九组）。

## SYN-19 · 组合与时序分开描述 · [MUST]

**规则**：复杂电路的**组合逻辑**与**时序逻辑**必须分到**两个 `always`** 里：一个只描述"算"，一个只描述"存"。

```verilog
// 好：算与存分开
always @*                       // 组合：只管算
begin
    acc_nxt = acc + din;
    cmp     = (acc_nxt > THRES);
end

always @(posedge clk_sys or negedge rst_sys_n)   // 时序：只管存
begin
    if (rst_sys_n == 1'b0)
        acc <= 32'd0;
    else if (en)
        acc <= acc_nxt;
end

// 差：一个块里既算又存，复位后组合量也变，仿真与综合对中间值的理解不一致
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0)
        acc <= 32'd0;
    else if (en) begin
        acc     <= acc + din;           // 时序
        cmp_reg <= (acc + din) > THRES; // 组合结果被寄存，但算法藏在这里
    end
end
```

**理由**：
1. 组合量可以用 `always @*` 单独验证（喂输入看输出），混在时序块里就没法单独测
2. 综合工具对"块内混合"的优化结果依赖写法，时序分析时要多绕一层
3. 状态机天然是三段式（`SYN-10`），本条是它在一般逻辑上的推广

**例外**：简单逻辑（一个寄存器的直接打拍、纯赋值）允许写在一个时序块内，不需要为一行代码拆两个块。

## SYN-20 · 单模块单沿 · [MUST]

**规则**：同一模块内只使用时钟的**同一个沿**（全 `posedge` 或全 `negedge`）。若确实需要上升沿与下降沿都用，**分两个模块**实现，各自只用单沿，模块间按普通交接处理。

```verilog
// 差：同一模块里两个沿，等价于两个"半周期相位"的时钟域
always @(posedge clk_sys) q_a <= d;
always @(negedge clk_sys) q_b <= q_a;

// 好：拆成两个模块，各自单沿
module ddr_rise ( ... );    // 只用 posedge clk_sys
module ddr_fall ( ... );    // 只用 negedge clk_sys
```

**理由**：双沿混用会让静态时序分析要在半周期上切分，等效于两个时钟域，却又没有做跨域处理；而且这类代码在波形上"看着是一拍"，实际差半拍，是典型的"仿真对、上板错"来源。

## SYN-21 · 异步复位与异步置位不得同时有效 · [MUST]

**规则**：同一个寄存器不得同时挂在异步复位和异步置位上；`always` 的敏感列表里不得同时出现 `negedge rst_n` 与 `negedge set_n`（或 `posedge` 组合）。

```verilog
// 差：敏感列表里同时有复位与置位，两者同时有效时结果取决于工具
always @(posedge clk_sys or negedge rst_sys_n or negedge set_n)
begin
    if (rst_sys_n == 1'b0)
        q <= 1'b0;
    else if (set_n == 1'b0)
        q <= 1'b1;
    else
        q <= d;
end

// 好：只用复位，置位用同步逻辑表达
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0)
        q <= 1'b0;
    else if (set_req)
        q <= 1'b1;
    else
        q <= d;
end
```

**理由**：异步复位/置位同时有效时，触发器的最终状态由工艺单元内部结构决定（有的复位优先、有的置位优先），跨器件、跨版本都可能变；静态时序分析也无法给出确定结论。

## SYN-22 · 驱动完整性 · [MUST]

**规则**：
1. **不得在模块内部驱动 `input`**（`input` 由上层驱动，内部再驱动就是多驱动/冲突）
2. 模块内**不存在没有驱动源的信号**：每个 `wire`/`reg` 都必须有唯一驱动（`assign`、`always` 或例化输出）
3. 端口中的**输出信号必须有驱动**，不得出现"声明了输出但内部从来没赋值"

```verilog
// 差 1：内部驱动 input
input  wire        cfg_en;
assign cfg_en = 1'b0;               // 非法：input 不能被内部驱动

// 差 2：输出无驱动
output wire [7:0]  dout;            // 内部从未 assign / 从未例化连接

// 差 3：写了 assign 但右边引用了不存在的信号（default_nettype none 时会报错，否则静默成线）
assign dout = data_out;             // data_out 未声明
```

**检查手段**：elaborate / compile 阶段不得出现 `no driver`、`multiple drivers`、`implicit net` 三类告警。这三类告警在综合与仿真里都会"通过"，只在上板后表现为随机行为，必须清零。
