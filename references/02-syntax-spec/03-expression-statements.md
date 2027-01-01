# 02-03 表达式、赋值与语句

> 规则域：`EXP`（表达式/操作符）、`STM`（赋值语义/语句结构）。
> 上级：[02 语法规范总纲](README.md)

## 规则速查

| 编号 | 级别 | 规则摘要 |
|------|------|----------|
| EXP-01 | [MUST] | 理解"自决定 / 上下文决定"求值规则；中间结果必须声明足够位宽 |
| EXP-02 | [MUST] | 禁止 `===`、`!==`（不可综合） |
| EXP-03 | [SHOULD] | 移位量应为常数；变长移位用 `case` 展开并注明理由 |
| EXP-04 | [MUST] | 拼接/复制次数必须为常数；不得对拼接结果整体赋值 |
| EXP-05 | [MUST] | 位选择必须在声明范围内；变址访问用 `+:`/`-:` 并做边界保护 |
| EXP-06 | [MUST] | 禁止用位操作符 `&`/`|` 代替逻辑操作符 `&&`/`||`（反之亦然） |
| EXP-07 | [SHOULD] | 除法/取模的除数应为 2 的幂常数；非常数除法须走 IP |
| EXP-08 | [MUST] | 单层 `?:` 允许；嵌套 `?:` 与多分支判决禁止，改 `if-else` 或 `case` |
| EXP-09 | [MUST] | 分组不直观时必须显式加括号，禁止依赖优先级 |
| EXP-10 | [MUST] | 二元/比较/赋值运算符两侧各留一个空格；单目与高优先级运算符紧贴操作数 |
| EXP-11 | [BAN] | 禁止给信号赋 `x` 态（避免 x 扩散，掩盖真实缺陷） |
| STM-01 | [MUST] | 时序逻辑用非阻塞 `<=`，组合逻辑用阻塞 `=` |
| STM-02 | [MUST] | 同一个 `always` 块内禁止混用阻塞与非阻塞 |
| STM-03 | [MUST] | 非阻塞赋值不得带单位延时；旧 `#DLY` 写法仅限仿真分支 |
| STM-04 | [MUST] | 一个 `always` 块只有一个时钟信号、只有一个边沿 |
| STM-05 | [MUST] | 时序 `always` 敏感列表只允许沿触发事件，不得出现电平触发 |
| STM-06 | [MUST] | 组合 `always` 用 `@*`；禁止手写不完整敏感列表 |
| STM-07 | [MUST] | 一个 `always` 只有一个事件列表 |
| STM-08 | [MUST] | 所有 `if`/`case` 分支完整闭合，`case` 必须有 `default` |
| STM-09 | [SHOULD] | `casez` 谨慎使用；`casex` 默认禁止 |
| STM-10 | [BAN] | RTL 中禁止 `initial`、禁止对信号做上电初始化赋值 |
| STM-11 | [BAN] | RTL 中禁止 `#延时`、`wait`、`fork-join`、`disable`、`event` |
| STM-12 | [BAN] | 禁止 `force`/`release`/过程 `assign`/`deassign` |
| STM-13 | [BAN] | 禁止 `while`、`repeat`、`forever`；`for` 只用于常数边界展开 |
| STM-14 | [BAN] | RTL 中禁止系统函数与系统任务 |
| STM-15 | [BAN] | 禁止 `task`、UDP、`specify`、门级原语、PLI |
| STM-16 | [MUST] | 函数必须是纯组合、单返回、无时序；函数名全大写 |
| STM-17 | [MUST] | `generate` 块必须有标号；`genvar` 显式声明 |
| STM-18 | [MUST] | `begin/end` 配对；`end` 后可加注释标明所属块 |
| STM-19 | [MUST] | 平行结构用 `case`，有优先级/嵌套用 `if-else` |
| STM-20 | [MUST] | 同一变量只能在一个 `always` 中赋值，且块内不得重复赋值 |
| STM-21 | [MUST] | 复位的判断表达式、极性、命名必须与敏感列表严格一致 |
| STM-22 | [MUST] | `case` 的 item 必须是常数 |
| STM-23 | [BAN] | 禁止用常数作为 `if` 的条件表达式 |
| STM-24 | [MUST] | 条件必须是 1bit；禁止 `if(!rst_n)`、`if(rst_n==0)`；多比特须显式比较 |
| STM-25 | [SHOULD] | `if-else` 嵌套不超过 5 级 |
| STM-26 | [SHOULD] | 除移位寄存器与条件同构块外，一个 `always` 只对一个变量赋值 |

---

## EXP-01 · 位宽求值规则 · [MUST]

**规则**：写表达式前先判断"这个式子的位宽由谁决定"。

| 规则 | 内容 |
|------|------|
| 自决定表达式 | 位宽只由自身操作数决定：拼接 `{a,b}`、比较 `a>b`（结果 1bit）、缩减运算 `&a` |
| 上下文决定表达式 | 位宽会被赋值目标/外层表达式拓宽：算术 `+ - *`、位运算、`?:`、移位 |
| 关键推论 1 | `assign c[15:0] = a[7:0] + b[7:0];` 中加法按 **16bit** 进行，不会溢出；但 `wire [7:0] s = a + b;` 会截断 |
| 关键推论 2 | 乘法结果位宽 = 两操作数位宽的**较大者**（不是之和），要更宽结果必须显式扩位 |

```verilog
// 好：先扩位再运算
wire [15:0] a_ext = {8'h00, a};
wire [15:0] b_ext = {8'h00, b};
wire [15:0] sum   = a_ext + b_ext;

// 差：中间结果是 8bit，进位丢失且无告警
wire [7:0]  sum8 = a + b;
wire [15:0] bad  = sum8;
```

**要求**：任何"先算后扩"的写法视为缺陷；扩位必须在运算前完成。

## EXP-02 · 禁止 `===` / `!==` · [MUST]

**规则**：`===`、`!==` 是四值逻辑的精确相等，综合器不支持。RTL 中一律用 `==`、`!=`。

```verilog
// 差
if (state === 2'b00) ...

// 好
if (state == 2'b00) ...
```

**注意**：`==` 遇到 `x`/`z` 返回 `x`，因此 RTL 中不应依赖"值是否为 x"的判断——那属于仿真检查，放到 testbench 用 `===` 做断言（见 `03-sim-stimulus`）。

## EXP-03 · 移位 · [SHOULD]

**规则**：移位量优先用常数。变长移位（桶形移位器）会带来明显的组合级数与面积开销，使用前必须评估时序。

**注意结果位宽**：`1 << i` 中 `1` 是 32bit 无符号，结果也是 32bit，赋给 8bit 信号会被截断。

```verilog
// 好：常数移位 + 显式位宽
wire [7:0] flag = 8'b0000_0001 << 3;
assign gnt = (8'd1 << idx);              // idx 变长：确认工具支持并评估时序

// 差
assign mask = 1 << idx;                  // 32bit 结果赋给窄信号，隐式截断
```

**放宽说明**：早期工具链要求移位量必须是常数，现代综合器普遍支持桶形移位器。本规范允许变长移位，条件为：① 评估组合级数与资源；② 时序收敛通过；③ 在代码注释中写明"变长移位，已评估时序"。

## EXP-04 · 拼接与复制 · [MUST]

**规则**：
- `{a, b}` 自决定位宽 = 各段之和；**不能**对拼接整体赋值（`{a,b} = c` 非法）
- 复制 `{N{x}}` 中 `N` 必须是常数
- 拼接段不允许省略位宽（`{8'h0, din}` 合法；`{0, din}` 非法）

```verilog
// 好
wire [31:0] word  = {8'h00, 8'h5A, data_hi, data_lo};
wire [15:0] zeros = {8{2'b00}};

// 差
assign {hi, lo} = bus;                   // 非法
wire [7:0] bad = {4'd0, din};            // 位宽不匹配（4+8=12 → 截断成 8）
```

**常用技巧**：多比特常量用下划线分组便于核对，如 `16'b1010_0000_1111_0001`。

## EXP-05 · 位选择与部分选择 · [MUST]

**规则**：
- 常数索引：`bus[3]`、`bus[7:4]` 直接写
- 变量索引：用 2001 的 `+:` / `-:`，`bus[base +: WIDTH]`（从 base 向上取 WIDTH 位）；禁止 `bus[base+3 : base]`（范围索引必须常数）
- 变址访问必须保证 `base + WIDTH <= 总位宽`；越界时仿真得 `x`，综合行为未定义
- 位宽为 1 的信号不得做位选

```verilog
// 好
wire [3:0] nib = bus[base +: 4];
wire [0:0] lsb = bus[0:0];

// 差
wire [3:0] bad = bus[base+3 : base];     // 变量不能做范围索引
wire       oob = bus[idx];               // idx 可能 ≥ 位宽，无保护
```

## EXP-06 · 位操作与逻辑操作 · [MUST]

**规则**：`&`/`|`/`^`/`~` 逐位运算；`&&`/`||`/`!` 逻辑运算（结果 1bit）。二者不得混用于同一意图。

```verilog
// 差：本意是"两个条件都成立"，写成按位与
if (a & b) begin ... end

// 好
if (a && b) begin ... end

// 好：位掩码就该用按位与
wire [7:0] masked = data & 8'h0F;
```

**缩减运算**（`&bus`、`|bus`、`^bus`）用于奇偶校验与"任意位为 1"，合法且高效。

## EXP-07 · 除法与取模 · [SHOULD]

**规则**：
- 除数/模数为 2 的幂常数时，工具会优化成移位；否则生成除法器电路
- 非常数除法的数据通路必须使用除法 IP
- 环形缓冲地址回卷优先用掩码或条件回卷，不用 `%`

```verilog
// 好：DEPTH 为 2 的幂
localparam DEPTH = 1024;
wire [9:0] wr_ptr_nxt = (wr_ptr + 10'd1) & (DEPTH - 1);

// 差
wire [9:0] wr_ptr_nxt = (wr_ptr + 1) % DEPTH;
```

## EXP-08 · 条件运算符 · [MUST]

**规则**：
- **允许**：单层、二选一的简单判断，如 `assign y = sel ? a : b;`
- **禁止**：嵌套 `?:`；用 `?:` 表达三个及以上分支的判决
- 多分支/有优先级的判决一律改用 `if-else` 或 `case`

理由：嵌套 `?:` 必须逐条路径推演才能读懂，且与"条件完整性"要求冲突。

```verilog
// 差：三层嵌套，无法一眼读懂
assign c = (!ic && !rc) ? 1'b0 : (ic ? rc : ic);

// 好
always @*
begin
    if ((ic == 1'b0) && (rc == 1'b0))
        c = 1'b0;
    else if (ic == 1'b1)
        c = rc;
    else
        c = ic;
end
```

## EXP-09 · 括号 · [MUST]

**规则**：分组不直观时**必须**加括号，禁止依赖优先级记忆。混用 `&&`、`||`、`==`、位运算的表达式一律加括号。

```verilog
// 差
if (&a == 1'b1 && !flag == 1'b1 || b == 1'b1)

// 好
if (((&a) == 1'b1) && ((!flag) == 1'b1) || (b == 1'b1))
```

## EXP-10 · 空格 · [MUST]

**规则**：
- 二元运算符、比较运算符、赋值符（`<=`、`=`、`==`、`+`、`&&`）两侧各留一个空格
- 单目运算符（`!`、`~`、`&` 缩减）紧贴操作数
- 位宽书写 `[DATA_W - 1 : 0]` 中减号两侧留空格，冒号两侧留空格
- 长表达式为显示结构可以省略高优先级运算符前的空格，但**同一个表达式内风格必须统一**

```verilog
// 好
if (((&a) == 1'b1) && ((!flag) == 1'b1) || (b == 1'b1))
assign sum = a + b;
assign y   = en ? data_a : data_b;

// 差
if(&a==1'b1&&!flag==1'b1)
assign sum=a+b;
```

---

## STM-01 / STM-02 · 赋值语义 · [MUST]

| 场景 | 赋值符 | 原因 |
|------|--------|------|
| 组合逻辑（`always @*`） | `=` 阻塞 | 顺序求值、即刻更新；用 `<=` 会推出意外寄存器并与综合不一致 |
| 时序逻辑（`always @(posedge clk)`） | `<=` 非阻塞 | 同拍所有寄存器同时更新，正确表达"用上一拍值算下一拍" |
| 时序+组合同一块 | `<=` 非阻塞 | 块内含时钟沿即按时序处理 |
| 同一 `always` 内 | **禁止混用** | 求值顺序依赖，仿真对上板错的经典来源 |

```verilog
// 好：非阻塞做交换，一步完成
always @(posedge clk_sys)
begin
    a <= b;
    b <= a;
end

// 差：阻塞赋值做交换 → 两个都变成 b
always @(posedge clk_sys)
begin
    a = b;
    b = a;
end
```

## STM-03 · 非阻塞赋值不加延时 · [MUST]

**规则**：RTL 中非阻塞赋值不得带 `#延时`（旧写法 `q <= #`DLY 1'b1;`）。延时在综合时被忽略，只在仿真中改变更新时刻，会造成"仿真对、硬件错"以及与其他块竞争。

```verilog
// 差（RTL 中禁止）
myreg <= #`DLY 1'b1;

// 好
myreg <= 1'b1;
```

**放宽说明**：早期流程用 `` `DLY `` 宏做仿真对齐，目的是让波形在同拍内呈现"先算后变"。该做法在纯 RTL 中已无必要。若团队仍需要，**只允许**放在仿真分支内，且不改变逻辑语义：

```verilog
`ifdef SIMULATION
    myreg <= #`DLY 1'b1;
`else
    myreg <= 1'b1;
`endif
```

## STM-04 / STM-05 / STM-07 · `always` 结构 · [MUST]

**规则**：
1. 一个 `always` 块**只能有一个时钟信号**，且**只有一个边沿**（全上升沿或全下降沿）
2. 时序块敏感列表**只允许沿触发事件**（`posedge`/`negedge`），不得出现电平事件
3. 一个 `always` 只有一个事件控制 `@(...)`，禁止把多个不相关时钟堆在一起

```verilog
// 好：标准异步复位时序块（两个沿：时钟沿 + 复位下降沿）
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0)
        q <= 8'd0;
    else
        q <= d;
end

// 差 1：两个时钟域混在一个块
always @(posedge clk_a or posedge clk_b) begin ... end

// 差 2：电平敏感混入时序块
always @(posedge clk_sys or rst_sys_n) begin ... end
```

> "两个时钟都要响应"的需求，必须用同步器/握手/异步 FIFO 实现（见 `04-synthesis-style.md` §CDC），不能靠堆敏感列表。

## STM-06 · 组合逻辑敏感表 · [MUST]

**规则**：组合 `always` 一律写 `always @*`（或 `always @(*)`），**不手写列表**。手写列表漏项会造成仿真与综合不一致（仿真少算、综合多算），且工具会报 warning。

```verilog
// 好
always @*
begin
    case (sel)
        2'd0:    y = a;
        2'd1:    y = b;
        2'd2:    y = c;
        default: y = 8'd0;
    endcase
end

// 差：漏了 c
always @(a or b or sel) begin ... end
```

**例外**：若团队工具链要求显式列表（极少数），必须由工具自动生成，不手写。

## STM-08 · 分支完整性 · [MUST]

**规则**：
- `if` 与 `else` 搭配使用，缺省条件写 `else`
- 条件判别式要覆盖全部可能取值
- `case` 必须有 `default`；`default` 不得为空，要给确定赋值或回安全态
- 组合逻辑中"某条路径没赋值" = 推出锁存器（见 `SYN-12`）

```verilog
// 好：default 兜底 + 每分支都有赋值
always @*
begin
    next_state = state;                 // 先给默认值，再覆盖
    case (state)
        S_IDLE: if (start) next_state = S_RUN;
        S_RUN : if (done)  next_state = S_IDLE;
        default:           next_state = S_IDLE;
    endcase
end
```

## STM-09 · `casez` / `casex` · [SHOULD]

**规则**：`casex` 默认禁止（把 `x` 也当通配，掩盖未初始化与竞争）；`casez` 仅用于真正的无关位匹配（如指令译码），并注释说明哪些位是 don't care。

```verilog
// 可接受：译码，低位为 don't care
casez (opcode)
    8'b1010_0000: ...
    8'b1010_01??: ...      // low 2 bits not decoded
    default:      ...
endcase
```

## STM-10 · 禁止 `initial` 与上电初始化 · [BAN]

**规则**：RTL 中禁止 `initial` 块，禁止 `reg x = 1'b0;` 声明时赋初值。所有寄存器状态必须由**复位**建立。

理由：
- FPGA 上电触发器确有初值，但 ASIC 流程不成立，代码不可移植
- 门级仿真/形式验证把初值当 `x`，验证结论不可信
- 依赖上电初值会掩盖"复位不完整"的真实缺陷

```verilog
// 差
reg [7:0] cnt = 8'd0;
initial begin
    state = IDLE;
end

// 好
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0) begin
        cnt   <= 8'd0;
        state <= IDLE;
    end else begin
        ...
    end
end
```

**例外**：存储器初值（ROM 表）用 IP 的初始化文件（`.coe`/`.mif`）或综合属性指定，不在 RTL 写 `initial`。

## STM-11 / STM-12 / STM-13 · 禁用语句 · [BAN]

| 语句 | 为什么禁 | 替代 |
|------|----------|------|
| `#延时` | 综合忽略，仿真/硬件不一致 | 计数器/状态机表达时间 |
| `wait(expr)` | 不可综合 | 状态机轮询 |
| `fork...join` | 并行块不可综合 | 拆成多个 `always` |
| `disable` | 跳出命名块，不可综合 | 状态标志 + 条件 |
| `event` 变量 / `->` | 不可综合 | 脉冲信号 |
| `force`/`release` | 仅调试用 | 板上用 ILA 观测，不写进 RTL |
| 过程 `assign`/`deassign` | 不可综合 | 普通 `always` 赋值 |
| `while`/`repeat`/`forever` | 展开次数不定 | `for`（常数边界）+ `generate` |

```verilog
// 差（全部禁止出现在 rtl/ 目录）
initial #10 rst_n = 1'b1;
always @(posedge clk) wait (ready) q <= d;
fork
    a = 1'b1;
    b = 1'b0;
join
event ev;
-> ev;
force dut.sig = 1'b0;
```

**`for` 的正确用法**：常数起点 + 常数终点 + 常数步长，静态展开。

```verilog
// 好：常数边界，展开成并行逻辑
always @*
begin
    parity = 1'b0;
    for (i = 0; i < 8; i = i + 1) begin
        parity = parity ^ data[i];
    end
end

// 更好：缩减运算，无需循环
assign parity = ^data;

// 差：边界来自运行时信号
for (i = 0; i < len; i = i + 1) ...
```

## STM-14 / STM-15 · 系统函数、任务与不可综合结构 · [BAN]

**规则**：
- RTL 中禁止任何 `$` 开头的系统函数/任务：`$display`、`$monitor`、`$time`、`$random`、`$finish`、`$readmemh`、`$fopen` …
- 例外：仿真代码（`tb/`）与 `` `ifdef SIMULATION `` 分支内允许
- 禁止 `task`（综合支持差、易写出多驱动）；需要复用组合逻辑时用 `function`
- 禁止 UDP（`primitive`）、`specify` 块、门级原语（`and`/`or`/`nand`/`buf`/`not`/`tran`/`cmos`…）、`macro_module`、PLI

**门级原语禁用理由**：FPGA 没有对应的门级资源模型，写 `and u1(y,a,b)` 只是让工具再翻译一次，徒增不可移植性；`assign y = a & b;` 等价且清晰。

## STM-16 · 函数规范 · [MUST]

**规则**：可综合函数必须满足
1. 只做组合运算，不含 `always`、不含时序、不含延时
2. 恰好一个返回值（`function [W-1:0] FUNC_NAME;`），通过给函数名赋值返回
3. 所有输入以 `input` 声明在函数体内（2001 不支持 ANSI 函数头）
4. 内部变量局部声明，不得读写外部信号（无副作用）
5. 条件完整，不得因分支不满足而"保持上次值"（会推出锁存器）
6. **函数名全大写**（与参数、宏同一规则，见 `LEX-01`）

```verilog
function [15:0] CRC16_STEP;
    input [15:0] crc;
    input [7:0]  din;
    reg   [15:0] c;
    integer      i;
    begin
        c = crc ^ {8'h00, din};
        for (i = 0; i < 8; i = i + 1) begin
            if (c[15])
                c = {c[14:0], 1'b0} ^ 16'h1021;
            else
                c = {c[14:0], 1'b0};
        end
        CRC16_STEP = c;
    end
endfunction
```

**常数函数**可用于计算位宽，替代 2005 才有的 `$clog2`：

```verilog
function integer CLK_LOG2;
    input integer value;
    integer v;
    begin
        v = value - 1;
        for (CLK_LOG2 = 0; v > 0; CLK_LOG2 = CLK_LOG2 + 1)
            v = v >> 1;
    end
endfunction

localparam ADDR_W = CLK_LOG2(DEPTH);
```

> 若工具链已支持 1364-2005 的 `$clog2`，可直接使用；但需在项目规范中显式声明"允许 2005 扩展"，否则按上面的函数写。

## STM-17 · `generate` · [MUST]

**规则**：
- `genvar` 显式声明在 `generate` 外部
- 每个 `for`/`if` 生成块必须带标号（`begin : LABEL`），否则层次名不可控，无法在约束与调试中引用
- `generate-if` 两个分支都必须可综合
- 生成块内只允许放结构化/过程语句，不得混入仿真语句

```verilog
genvar gi;
generate
    for (gi = 0; gi < LANE_NUM; gi = gi + 1) begin : G_LANE
        always @(posedge clk_sys or negedge rst_sys_n)
        begin
            if (rst_sys_n == 1'b0)
                lane_acc[gi*8 +: 8] <= 8'd0;
            else
                lane_acc[gi*8 +: 8] <= lane_acc[gi*8 +: 8] + lane_din[gi*8 +: 8];
        end
    end
endgenerate
```

## STM-18 · 块配对与标注 · [MUST]

**规则**：每个 `begin` 必须有对应 `end`；长模块中 `end` 后可加注释标明所属块；命名块（`begin : NAME`）只用于 `generate` 标号（`disable` 已禁用）。

```verilog
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0) begin
        ...
    end else if (en) begin
        ...
    end
end // always @(posedge clk_sys)
```

## STM-19 · `if-else` 与 `case` 的选择 · [MUST]

**规则**：

| 判决形态 | 用什么 | 理由 |
|----------|--------|------|
| 可写成平行分支（地址译码、多路选择、指令译码） | `case` | 综合结果是多路选择器，结构一目了然，工具还能进一步优化 |
| 条件之间有优先级、存在嵌套或重复判断 | `if-else` | `case` 表达不出优先级，强行套用会写错 |
| 简单二选一 | `?:`（单层） | 见 `EXP-08` |

```verilog
// 好：平行结构用 case（地址译码）
always @*
begin
    case (addr)
        2'b00:   cs0_n = 1'b0;
        2'b01:   cs0_n = 1'b1;
        2'b10:   cs0_n = 1'b0;
        default: cs0_n = 1'b1;
    endcase
end

// 好：有优先级用 if-else
always @*
begin
    if (err_fatal)
        level = 2'd3;
    else if (err_major)
        level = 2'd2;
    else
        level = 2'd0;
end
```

## STM-20 · 赋值唯一性 · [MUST]

**规则**：
1. 同一个 `reg` 变量**只能在一个 `always` 块中赋值**（多驱动 = 综合报错或行为不可预期）
2. **同一个 `always` 内不得对同一变量重复赋值**（后一次赋值会覆盖前一次，等于逻辑错误）
3. 推荐**一个 `always` 只给一组条件相同的变量赋值**；若为了可读性把条件相同的一组变量放在同一块里，必须成组注释，并注意组合块中不得推出 Latch

```verilog
// 差：同一块内对 out 重复赋值，前一次被覆盖
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0)
        out <= 1'b0;
    else
        out <= 1'b1;
        out <= 1'b0;        // 覆盖上一行，逻辑错误
end

// 好
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0)
        out <= 1'b0;
    else
        out <= 1'b1;
end
```

## STM-21 · 复位书写一致性 · [MUST]

**规则**：
- 复位判断表达式、极性、名字必须与敏感列表**严格对应**：敏感列表写 `negedge rst_sys_n`，判断就写 `if (rst_sys_n == 1'b0)`
- 复位必须**异步**（放在敏感列表里），不得写成同步复位后再补 `negedge`
- 所有复位低电平有效（`LEX-05`）
- 复位分支必须是块内**第一个**分支
- **条件表达式必须是 1bit value**：写成 `if (rst_sys_n == 1'b0)`，**禁止** `if (!rst_sys_n)`、`if (rst_sys_n == 0)`（理由见 `STM-24`）

```verilog
// 好：敏感列表 negedge rst_sys_n ←→ 判断 == 1'b0
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0)
        q <= 8'd0;
    else
        q <= d;
end

// 差 1：敏感列表 negegde，判断写 == 1'b1 → 极性矛盾
// 差 2：敏感列表写 posedge rst_sys_n → 高有效，与其他模块不一致
// 差 3：复位不在第一个分支，或写在 if 链中间
```

## EXP-11 · 禁止给信号赋 `x` 态 · [BAN]

**规则**：RTL 中不得出现 `1'bx`、`{W{1'bx}}`、`'bx` 等给信号赋 `x` 的写法，也不得用 `x` 作"不关心"占位。

**理由**：
- `x` 会沿数据通路扩散，仿真时把"某个寄存器没复位"的真实缺陷掩盖成"一大片 x"，定位成本极高
- 综合器对 `x` 的处理因工具而异（有的当 0、有的当 don't care 做优化），"仿真对、上板错"的经典来源
- 真正需要"不关心"语义的地方（如 `casez` 通配、`case` 的无关位），用 `?` 表达（`LEX-12`），不用 `x`

```verilog
// 差
assign din = 8'bxxxxxxxx;
always @* dout = 8'bx;              // 组合输出被赋 x
if (sel) q <= 8'bx;                 // 某分支赋 x 当 don't care

// 好
assign din = 8'h00;                 // 无数据时给确定值
always @*
begin
    dout = 8'h00;
    if (sel)
        dout = din;
end

// 好：确实需要通配时用 casez + ?
casez (opcode)
    8'b1010_0000: is_alu = 1'b1;
    8'b1010_01??: is_mem = 1'b1;
    default:      ;
endcase
```

## STM-22 · `case` 的 item 必须是常数 · [MUST]

**规则**：`case`/`casez` 的每个 item 必须是**常数表达式**（字面量、`parameter`/`localparam`、常数拼接），不得使用变量或信号。

```verilog
// 好
case (state)
    S_IDLE: next_state = S_RUN;
    S_RUN : next_state = S_IDLE;
    default: next_state = S_IDLE;
endcase

// 差：item 用了信号，综合器无法展开成多路选择
case (state)
    cnt:  next_state = S_RUN;       // cnt 是变量
    default: next_state = S_IDLE;
endcase
```

**理由**：`case` 综合出来是比较器阵列/多路选择器，item 为非常数时无法静态展开，工具会报错或生成不可预期的结构。

## STM-23 · 禁止常数作为 `if` 条件 · [BAN]

**规则**：`if` 的条件不得是常数（`if (1)`、`if (0)`、`if (1'b1)`、`if (PARAM)` 其中 `PARAM` 为常数）。

**理由**：
- `if (0)` 的分支永远不执行，`if (1)` 的条件永远成立——这类写法要么是调试残留，要么是想用常数"开关"某段逻辑，两种都让读者无法判断意图
- 综合器会把死分支直接优化掉，仿真与综合的告警也不一致
- 需要编译期开关时用 `generate if`（`STM-17`）或 `` `ifdef ``（`LEX-18`），语义明确

```verilog
// 差
if (1)  begin ... end               // 调试残留
if (0)  begin ... end               // 死逻辑
if (USE_DDR) begin ... end          // 用常数开关，应改用 generate if

// 好：编译期开关用 generate
generate
    if (USE_DDR) begin : G_DDR
        ...
    end
endgenerate
```

## STM-24 · 条件表达式必须是 1bit · [MUST]

**规则**：`if`/`case`/`while`/三目运算符的条件必须是 **1bit 结果**。多比特信号直接作条件表示"非零判断"，读者极易误解。

| 写法 | 判定 | 说明 |
|------|------|------|
| `if (rst_sys_n == 1'b0)` | ✅ 推荐 | 复位判断的标准形式 |
| `if (!rst_sys_n)` | ❌ 禁止 | 逻辑非的极性不直观，且与"1bit 比较"风格不统一 |
| `if (rst_sys_n == 0)` | ❌ 禁止 | 无位宽常量（`LEX-11`） |
| `if (din_vld)` | ✅ 允许 | 1bit 控制信号的裸判断，语义无歧义 |
| `if (stage_ce)` | ✅ 允许 | 同上 |
| `if (dout_rdy \| ~dout_vld)` | ✅ 允许 | 复合表达式，结果为 1bit |
| `if (cnt)` | ❌ 禁止 | 多比特当布尔，应写 `if (cnt != CNT_W'd0)` |
| `if (data[7:0])` | ❌ 禁止 | 向量当条件 |

**复位判断单独收紧**：`negedge rst_x` / `posedge rst_x` 对应的判断必须写成 `if (rst_x == 1'b0)` / `if (rst_x == 1'b1)`，与敏感列表严格对应（`STM-21`）。

```verilog
// 好
if (rst_sys_n == 1'b0) ...
if (din_vld & din_rdy) ...
if (cnt == CNT_MAX) ...
if (dout_rdy | ~dout_vld) ...

// 差
if (!rst_sys_n) ...                 // 禁止：复位必须用 == 比较
if (rst_sys_n == 0) ...             // 禁止：无位宽常量
if (cnt) ...                        // 禁止：多比特当条件
if (data[7:0]) ...                  // 禁止：向量当条件
```

**为什么复位要收紧、普通使能可以放松**：复位判断的极性一旦看错，整块逻辑在复位期间的行为就反了，且这种错误不会报错、只在特定上电顺序下暴露；而 `if (din_vld)` 这种使能判断极性由信号名（`vld` = 高有效）直接决定，风险低得多。

## STM-25 · `if-else` 嵌套层数 · [SHOULD]

**规则**：`if ... else if ...` 的嵌套层数不超过 **5 级**；超过时改用 `case`、拆成多个 `always`，或改成查表。

```verilog
// 差：6 级嵌套，缩进已经压到行尾
if (a) begin
    if (b) begin
        if (c) begin
            if (d) begin
                if (e) begin
                    if (f) begin
                        y = 1'b1;
                    end
                end
            end
        end
    end
end
```

**替代手法**（按优先级）：
1. 平行条件 → 改 `case`（`STM-19`）
2. 条件可编码 → 把条件拼成一个向量，用 `case` 查表
3. 逻辑可分层 → 拆成两个 `always`，中间用寄存器隔开

## STM-26 · 一个 `always` 只赋一个变量 · [SHOULD]

**规则**：**除移位寄存器与条件同构块外**，尽量一个 `always` 块只对一个变量赋值。

| 允许的例外 | 说明 |
|------------|------|
| 移位寄存器（`shift_reg <= {shift_reg[W-2:0], din}` 这类） | 同一变量，不涉及多变量 |
| 一组位段同属一个向量（`acc_w[i]` 与 `acc_w[j]` 同属 `acc_w`） | 视为同一变量 |
| 复位同步器等"多拍同一信号"的结构 | 仍属不同变量，必须拆分或明确注释说明为何合并 |

```verilog
// 好：每个 always 一个变量
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0)
        cnt <= 8'd0;
    else if (en)
        cnt <= cnt + 8'd1;
end

always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0)
        vld <= 1'b0;
    else
        vld <= en;
end

// 差：一块里三个变量，任何一个变量的复位值写错都难发现，
//     且三者的条件一旦分叉，就会出现"某个变量忘了写 else"
always @(posedge clk_sys or negedge rst_sys_n)
begin
    if (rst_sys_n == 1'b0) begin
        cnt <= 8'd0;
        vld <= 1'b0;
        err <= 1'b0;
    end else if (en) begin
        cnt <= cnt + 8'd1;
        vld <= 1'b1;
        if (bad)
            err <= 1'b1;
    end
end
```

**为什么细化到"一个变量"**：一块多变量时，"某个分支漏写某个变量"就是推出 Latch 或多驱动的温床；拆分后每个块的复位与分支覆盖都能单独核对，评审时可以逐块打勾。

**放宽条件（常用）**：
1. 多个变量**条件完全相同**（同一套 `if/else` 结构、同进同出）——允许合并，块前注释写明"这几个变量条件同构"
2. **同一时序级的关联寄存器**（如流水级的 `data`/`valid`/`count` 同拍推进、复位分支完全相同，参见 `pkt_pipe` 示例）：允许合并，块前注释写明"同拍推进、复位同源"
3. 复位分支里同时给多个寄存器赋复位值：复位分支必然同构，不视为违规——违规只针对 `else` 分支里条件分叉的情况
