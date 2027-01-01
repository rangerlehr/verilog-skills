# 05 参数化模块清单

> 状态：**已完成**。12 个可直接复用的模块，源码在 `assets/modules/`，每个文件自带例化示例（`INSTANCE EXAMPLE` 小节）。
> 上级：[06 参考设计](README.md)

## 0. 使用约定

1. **只改参数**：所有模块的差异都通过 `parameter` 表达，禁止改内部代码来适配场景；确需改内部实现时，说明原因并回写本文。
2. **模块名即文件名**：`fifo_async.v` 里只有 `fifo_async`，例化名 `<模块名>_inst`（`MOD-01`、`LEX-07`）。
3. **复位统一低有效**：`rst_<域>_n`，异步置位、同步释放（`DM-14`）；跨域模块两侧各有自己的复位端口。
4. **时钟统一 `clk_<域>`**：模块内只出现本域时钟，跨域模块例外（`DM-07`）。
5. **延迟写进文件头**：每个模块的 `Latency` 字段给出拍数，接入时必须同步更新接口时序表（`DM-01`）。
6. **不复制、不改名内部信号**：模块内部信号是私有实现，跨模块只通过端口通信（`DM-04`）。

### 模块一览

| 模块 | 用途 | 关键参数 | 何时用 |
|------|------|----------|--------|
| [`sync_bit`](#sync_bit) | 单 bit 电平同步 | `STAGE_N` | 慢变单 bit 跨域 |
| [`edge_detect`](#edge_detect) | 边沿检测 | `INIT_VAL` | 需要"变化事件" |
| [`pulse_sync`](#pulse_sync) | 单拍脉冲跨域 | `SYNC_STAGE` | 快时钟域的窄脉冲 |
| [`bus_handshake`](#bus_handshake) | 多 bit 握手 | `DATA_W`、`SYNC_STAGE` | 偶发命令/配置 |
| [`fifo_async`](#fifo_async) | 异步 FIFO | `DATA_W`、`DEPTH_LOG2` | 连续/突发数据流 |
| [`fifo_sync`](#fifo_sync) | 同步 FIFO | `DATA_W`、`DEPTH_LOG2` | 同域缓冲、看深度 |
| [`dpram`](#dpram) | 简单双口 RAM | `DATA_W`、`DEPTH_LOG2` | 独立读写口 |
| [`pipe_reg`](#pipe_reg) | 反压流水 | `DATA_W`、`STAGE_N` | 切关键路径 |
| [`clk_div`](#clk_div) | 整数分频 | `DIV_N` | 必须输出真时钟 |
| [`ce_gen`](#ce_gen) | 时钟使能 | `DIV_N` | 内部降速（首选） |
| [`crc_gen`](#crc_gen) | 参数化 CRC | `CRC_W`、`DATA_W`、`POLY` | 校验、帧尾 |
| [`rst_sync`](#rst_sync) | 复位同步 | `STAGE_N` | 每个时钟域一个 |

**选择顺序**：先按 `03-cdc.md` 的 `CDC-14` 判定信号类别，再回到本表选模块；不要先看模块再找用途。

### 参数速查（最常改的几个）

| 想做的事 | 改哪个参数 | 说明 |
|----------|-----------|------|
| 改数据位宽 | `DATA_W` | 所有带数据的模块通用 |
| 改 FIFO 深度 | `DEPTH_LOG2` | 深度必须是 2 的幂，`DEPTH_LOG2` ≥ 2 |
| 改同步器级数 | `STAGE_N` / `SYNC_STAGE` | 时钟比 > 3 时用 3 |
| 改分频比 | `DIV_N` | 伴随检查 `CNT_W` 是否够 |
| 换 CRC 标准 | `CRC_W` + `POLY` + `INIT` | 三者要匹配，且只支持非反射标准 |
| 改流水级数 | `STAGE_N` | 级数 = 拍数，接口时序要同步更新 |

---

## sync_bit

**单位电平同步器** · `assets/modules/sync_bit.v`

把单 bit 电平信号安全地搬进目的时钟域，2~3 级触发器。

### 参数

| 参数 | 默认 | 范围 | 说明 |
|------|------|------|------|
| `STAGE_N` | `2` | 2 ~ 3 | 同步级数；源时钟比目的快 3 倍以上时用 3 |
| `INIT_VAL` | `1'b0` | 1'b0 / 1'b1 | 第一次采样前的输出值 |

### 端口

| 端口 | 方向 | 位宽 | 说明 |
|------|------|------|------|
| `clk_dst` | input | 1 | 目的时钟 |
| `rst_dst_n` | input | 1 | 目的域复位，异步有效低 |
| `din_async` | input | 1 | 源域来的电平信号 |
| `dout_sync` | output | 1 | 目的域稳定电平 |

### 时序与资源

- 时序：STAGE_N 个目的时钟周期的延迟；被采到的时刻有 1 拍不确定。
- 资源：STAGE_N 个触发器，无组合逻辑。

### 使用条件

- 单 bit 信号
- 源信号稳定时间 ≥ 1.5~2 个目的时钟周期
- 允许 1~2 拍延迟与采样时刻不确定

### 禁用条件

- 单拍脉冲（可能被漏采，用 pulse_sync）
- 多 bit 总线逐 bit 同步（各 bit 不同拍，见 CDC-05）
- 需要精确知道变化发生在哪一拍

### 例化

```verilog
    sync_bit
    #(
        .STAGE_N                            (2                  ),
        .INIT_VAL                           (1'b0               )
    )
    sync_bit_inst
    (
        .clk_dst                            (clk_dst            ), // 100MHz
        .rst_dst_n                          (rst_dst_n          ),
        .din_async                          (src_level          ), // input [0 : 0]
        .dout_sync                          (dst_level          )  // output [0 : 0]
    );
```

### 说明

第一级不允许插入任何逻辑，只接原始信号；同步后不要接组合逻辑再进触发器。

---

## edge_detect

**边沿检测** · `assets/modules/edge_detect.v`

在本地时钟域内检测上升沿、下降沿与任意跳变，输出单拍脉冲。

### 参数

| 参数 | 默认 | 范围 | 说明 |
|------|------|------|------|
| `INIT_VAL` | `1'b0` | 1'b0 / 1'b1 | 第一次采样前的历史值 |

### 端口

| 端口 | 方向 | 位宽 | 说明 |
|------|------|------|------|
| `clk_sys` | input | 1 | 工作时钟 |
| `rst_sys_n` | input | 1 | 异步复位，低有效 |
| `sig_in` | input | 1 | 待检测信号（必须已在本域） |
| `rise_o` | output | 1 | 上升沿脉冲 |
| `fall_o` | output | 1 | 下降沿脉冲 |
| `both_o` | output | 1 | 任意跳变脉冲 |

### 时序与资源

- 时序：1 拍延迟，输出为单拍脉冲。
- 资源：1 个触发器 + 3 个 LUT。

### 使用条件

- 信号已与 clk_sys 同步（跨域时先过 sync_bit）
- 脉冲宽度 ≥ 1 个时钟周期

### 禁用条件

- 直接检测未同步的异步信号（边沿本身也是亚稳态）
- 一个周期内跳变多次的场合（只能看到一次）

### 例化

```verilog
    edge_detect
    #(
        .INIT_VAL                           (1'b0               )
    )
    edge_detect_inst
    (
        .clk_sys                            (clk_sys            ), // 100MHz
        .rst_sys_n                          (rst_sys_n          ),
        .sig_in                             (level_sync         ), // input [0 : 0]
        .rise_o                             (rise_pulse         ), // output [0 : 0]
        .fall_o                             (fall_pulse         ), // output [0 : 0]
        .both_o                             (                   )  // output [0 : 0]
    );
```

### 说明

跨域用法见 CDC-03：先同步再检测，两个模块串联。

---

## pulse_sync

**单拍脉冲跨域** · `assets/modules/pulse_sync.v`

把源域的单拍脉冲转成目的域的单拍脉冲，用 toggle + 边沿检测，不丢脉冲。

### 参数

| 参数 | 默认 | 范围 | 说明 |
|------|------|------|------|
| `SYNC_STAGE` | `2` | 2 ~ 3 | 同步级数 |

### 端口

| 端口 | 方向 | 位宽 | 说明 |
|------|------|------|------|
| `clk_src` | input | 1 | 源时钟 |
| `rst_src_n` | input | 1 | 源域复位 |
| `pulse_in` | input | 1 | 源域单拍脉冲 |
| `clk_dst` | input | 1 | 目的时钟 |
| `rst_dst_n` | input | 1 | 目的域复位 |
| `pulse_out` | output | 1 | 目的域单拍脉冲 |

### 时序与资源

- 时序：约 SYNC_N + 2 个目的时钟周期。
- 资源：1 + SYNC_N + 1 个触发器。

### 使用条件

- 只需事件语义，不要求脉冲个数严格对应
- 相邻脉冲间隔 ≥ SYNC_N + 2 个目的时钟周期
- 源脉冲可以是任意窄（1 拍即可）

### 禁用条件

- 脉冲密集且每个都要计数（会合并）
- 需要传递脉冲宽度

### 例化

```verilog
    pulse_sync
    #(
        .SYNC_STAGE                         (2                  )
    )
    pulse_sync_inst
    (
        .clk_src                            (clk_src            ), // 100MHz
        .rst_src_n                          (rst_src_n          ),
        .pulse_in                           (src_pulse          ), // input [0 : 0]
        .clk_dst                            (clk_dst            ), // 50MHz
        .rst_dst_n                          (rst_dst_n          ),
        .pulse_out                          (dst_pulse          )  // output [0 : 0]
    );
```

### 说明

两侧复位必须同源同时序，否则可能丢一次或重复一次。

---

## bus_handshake

**多 bit 握手同步** · `assets/modules/bus_handshake.v`

用 req/ack 电平握手把偶发的多 bit 数据搬到另一个时钟域，源端持有数据直到应答返回。

### 参数

| 参数 | 默认 | 范围 | 说明 |
|------|------|------|------|
| `DATA_W` | `8` | 1 ~ 128 | 数据位宽 |
| `SYNC_STAGE` | `2` | 2 ~ 3 | 同步级数 |

### 端口

| 端口 | 方向 | 位宽 | 说明 |
|------|------|------|------|
| `clk_src` | input | 1 | 源时钟 |
| `rst_src_n` | input | 1 | 源域复位 |
| `src_data` | input | DATA_W | 源数据（一次传输期间保持） |
| `src_vld` | input | 1 | 源端请求 |
| `src_rdy` | output | 1 | 源端可接受 |
| `clk_dst` | input | 1 | 目的时钟 |
| `rst_dst_n` | input | 1 | 目的域复位 |
| `dst_data` | output | DATA_W | 目的域数据 |
| `dst_vld` | output | 1 | 目的域单拍有效 |

### 时序与资源

- 时序：一次传输约 SYNC_N + 3 个目的周期；吞吐约 1 字 / 4~6 周期。
- 资源：约 2×SYNC_N + DATA_W + 4 个触发器。

### 使用条件

- 数据偶发（配置、命令、状态）
- 能接受一次往返的延迟
- 源端能被反压（看 src_rdy）

### 禁用条件

- 连续数据流（改用 fifo_async）
- 两侧复位不同源且可能单独复位

### 例化

```verilog
    bus_handshake
    #(
        .DATA_W                             (32                 ),
        .SYNC_STAGE                         (2                  )
    )
    bus_handshake_inst
    (
        .clk_src                            (clk_a              ), // 100MHz
        .rst_src_n                          (rst_a_n            ),
        .src_data                           (a_data             ), // input [DATA_W - 1 : 0]
        .src_vld                            (a_vld              ), // input [0 : 0]
        .src_rdy                            (a_rdy              ), // output [0 : 0]
        .clk_dst                            (clk_b              ), // 50MHz
        .rst_dst_n                          (rst_b_n            ),
        .dst_data                           (b_data             ), // output [DATA_W - 1 : 0]
        .dst_vld                            (b_vld              )  // output [0 : 0]
    );
```

### 说明

数据在 req 翻转前就保持稳定，目的域采样时已经稳定 ≥ SYNC_N 个周期，因此不受位偏斜影响。

---

## fifo_async

**异步 FIFO** · `assets/modules/fifo_async.v`

双时钟缓冲，读写独立；格雷码指针 + 两级同步，空满判断保守但绝不溢出。

### 参数

| 参数 | 默认 | 范围 | 说明 |
|------|------|------|------|
| `DATA_W` | `8` | 1 ~ 256 | 字宽 |
| `DEPTH_LOG2` | `4` | 2 ~ 12 | 深度 = 1 << DEPTH_LOG2，须 ≥ 2 |
| `SYNC_STAGE` | `2` | 2 ~ 3 | 指针同步级数 |

### 端口

| 端口 | 方向 | 位宽 | 说明 |
|------|------|------|------|
| `wr_clk` | input | 1 | 写时钟 |
| `wr_rst_n` | input | 1 | 写域复位，低有效 |
| `wr_en` | input | 1 | 写使能 |
| `wr_data` | input | DATA_W | 写数据 |
| `wr_full` | output | 1 | 满标志（保守） |
| `rd_clk` | input | 1 | 读时钟 |
| `rd_rst_n` | input | 1 | 读域复位，低有效 |
| `rd_en` | input | 1 | 读使能 |
| `rd_data` | output | DATA_W | 读数据 |
| `rd_vld` | output | 1 | 读数据有效（与 rd_data 对齐） |
| `rd_empty` | output | 1 | 空标志（保守） |

### 时序与资源

- 时序：写立即生效；读有一拍延迟，rd_vld 与 rd_data 同拍。空满因同步延迟而保守。
- 资源：1 块双口存储 + (2 × PTR_W × SYNC_N + 6) 个触发器。

### 使用条件

- 两侧时钟异步或频率不同
- 连续/突发数据流
- 两侧复位同源且同时有效

### 禁用条件

- 只传偶发单字（握手更省）
- 深度只 1~2 字（用 pipe_reg + 握手）
- DEPTH_LOG2 < 2（满判断需要两个高位）

### 例化

```verilog
    fifo_async
    #(
        .DATA_W                             (32                 ),
        .DEPTH_LOG2                         (5                  ),
        .SYNC_STAGE                         (2                  )
    )
    fifo_async_inst
    (
        .wr_clk                             (clk_a              ), // 100MHz
        .wr_rst_n                           (rst_a_n            ),
        .wr_en                              (a_vld              ), // input [0 : 0]
        .wr_data                            (a_data             ), // input [DATA_W - 1 : 0]
        .wr_full                            (a_full             ), // output [0 : 0]
        .rd_clk                             (clk_b              ), // 50MHz
        .rd_rst_n                           (rst_b_n            ),
        .rd_en                              (b_rdy              ), // input [0 : 0]
        .rd_data                            (b_data             ), // output [DATA_W - 1 : 0]
        .rd_vld                             (b_vld              ), // output [0 : 0]
        .rd_empty                           (b_empty            )  // output [0 : 0]
    );
```

### 说明

深度按突发长度与时钟比估算：最小深度 ≈ 突发长度 × (1 - 慢/快)，再乘 1.5~2 倍余量（03-cdc.md CDC-07）。

---

## fifo_sync

**同步 FIFO** · `assets/modules/fifo_sync.v`

单时钟 FIFO，用占用计数器产生空满，并把占用深度引出便于观测。

### 参数

| 参数 | 默认 | 范围 | 说明 |
|------|------|------|------|
| `DATA_W` | `8` | 1 ~ 256 | 字宽 |
| `DEPTH_LOG2` | `4` | 2 ~ 12 | 深度 = 1 << DEPTH_LOG2 |

### 端口

| 端口 | 方向 | 位宽 | 说明 |
|------|------|------|------|
| `clk_sys` | input | 1 | 工作时钟 |
| `rst_sys_n` | input | 1 | 异步复位，低有效 |
| `wr_en` | input | 1 | 写使能 |
| `wr_data` | input | DATA_W | 写数据 |
| `wr_full` | output | 1 | 满标志 |
| `rd_en` | input | 1 | 读使能 |
| `rd_data` | output | DATA_W | 读数据 |
| `rd_vld` | output | 1 | 读数据有效 |
| `rd_empty` | output | 1 | 空标志 |
| `level_o` | output | DEPTH_LOG2+1 | 当前占用量（调试用） |

### 时序与资源

- 时序：读有一拍延迟；空满当拍有效（由占用计数器直接比较）。
- 资源：1 块单口或双口存储 + 2×PTR_W + LEVEL_W + 1 个触发器。

### 使用条件

- 同速率或可同速率处理的场合
- 需要观测队列深度

### 禁用条件

- 两侧时钟异步（改用 fifo_async）

### 例化

```verilog
    fifo_sync
    #(
        .DATA_W                             (16                 ),
        .DEPTH_LOG2                         (6                  )
    )
    fifo_sync_inst
    (
        .clk_sys                            (clk_sys            ), // 100MHz
        .rst_sys_n                          (rst_sys_n          ),
        .wr_en                              (wr_en              ), // input [0 : 0]
        .wr_data                            (wr_data            ), // input [DATA_W - 1 : 0]
        .wr_full                            (wr_full            ), // output [0 : 0]
        .rd_en                              (rd_en              ), // input [0 : 0]
        .rd_data                            (rd_data            ), // output [DATA_W - 1 : 0]
        .rd_vld                             (rd_vld             ), // output [0 : 0]
        .rd_empty                           (rd_empty           ), // output [0 : 0]
        .level_o                            (level              )  // output [DEPTH_LOG2 : 0]
    );
```

### 说明

level_o 接到调试寄存器后可以直接看【队列有多满】，是上板定位最省事的仪表。

---

## dpram

**简单双口 RAM** · `assets/modules/dpram.v`

一个写口 + 一个读口，读写各自寄存，符合块 RAM 的推断形状。

### 参数

| 参数 | 默认 | 范围 | 说明 |
|------|------|------|------|
| `DATA_W` | `8` | 1 ~ 256 | 字宽 |
| `DEPTH_LOG2` | `4` | 2 ~ 16 | 深度 = 1 << DEPTH_LOG2 |

### 端口

| 端口 | 方向 | 位宽 | 说明 |
|------|------|------|------|
| `clk_a` | input | 1 | 写时钟 |
| `we_a` | input | 1 | 写使能 |
| `addr_a` | input | DEPTH_LOG2 | 写地址 |
| `din_a` | input | DATA_W | 写数据 |
| `clk_b` | input | 1 | 读时钟 |
| `addr_b` | input | DEPTH_LOG2 | 读地址 |
| `dout_b` | output | DATA_W | 读数据（寄存输出） |

### 时序与资源

- 时序：写 1 拍生效；读 1 拍延迟。
- 资源：1 块双口存储。

### 使用条件

- 需要独立读写口
- 单时钟使用时把 clk_a/clk_b 接同一个时钟

### 禁用条件

- 需要真正双写口、ECC 或特殊初始化（用 IP）
- 要求读写同拍同址读到新值（同址冲突行为由器件决定）

### 例化

```verilog
    dpram
    #(
        .DATA_W                             (32                 ),
        .DEPTH_LOG2                         (8                  )
    )
    dpram_inst
    (
        .clk_a                              (clk_sys            ), // 100MHz
        .we_a                               (ram_we             ), // input [0 : 0]
        .addr_a                             (ram_waddr          ), // input [DEPTH_LOG2 - 1 : 0]
        .din_a                              (ram_wdata          ), // input [DATA_W - 1 : 0]
        .clk_b                              (clk_sys            ), // 100MHz
        .addr_b                             (ram_raddr          ), // input [DEPTH_LOG2 - 1 : 0]
        .dout_b                             (ram_rdata          )  // output [DATA_W - 1 : 0]
    );
```

### 说明

阵列不复位，读数据在首次写入前无意义。

---

## pipe_reg

**带反压的流水寄存器** · `assets/modules/pipe_reg.v`

N 级打拍，保持 vld/rdy 语义；用于切断长组合路径，下游停顿时整条流水一起冻结。

### 参数

| 参数 | 默认 | 范围 | 说明 |
|------|------|------|------|
| `DATA_W` | `8` | 1 ~ 256 | 数据位宽 |
| `STAGE_N` | `2` | 1 ~ 16 | 级数 |

### 端口

| 端口 | 方向 | 位宽 | 说明 |
|------|------|------|------|
| `clk_sys` | input | 1 | 工作时钟 |
| `rst_sys_n` | input | 1 | 异步复位，低有效 |
| `din` | input | DATA_W | 输入数据 |
| `din_vld` | input | 1 | 输入有效 |
| `din_rdy` | output | 1 | 输入可接受 |
| `dout` | output | DATA_W | 输出数据 |
| `dout_vld` | output | 1 | 输出有效 |
| `dout_rdy` | input | 1 | 下游可接受 |

### 时序与资源

- 时序：STAGE_N 拍延迟；无反压时每拍一个数据。
- 资源：STAGE_N × (DATA_W + 1) 个触发器。

### 使用条件

- 需要切断关键路径且保持握手语义
- 下游反压时允许整条流水停顿

### 禁用条件

- 需要吸收速率差（用 FIFO）
- 路径有反馈（插寄存器会改变算法）

### 例化

```verilog
    pipe_reg
    #(
        .DATA_W                             (32                 ),
        .STAGE_N                            (3                  )
    )
    pipe_reg_inst
    (
        .clk_sys                            (clk_sys            ), // 100MHz
        .rst_sys_n                          (rst_sys_n          ),
        .din                                (pipe_din           ), // input [DATA_W - 1 : 0]
        .din_vld                            (pipe_din_vld       ), // input [0 : 0]
        .din_rdy                            (pipe_din_rdy       ), // output [0 : 0]
        .dout                               (pipe_dout          ), // output [DATA_W - 1 : 0]
        .dout_vld                           (pipe_dout_vld      ), // output [0 : 0]
        .dout_rdy                           (pipe_dout_rdy      )  // input [0 : 0]
    );
```

### 说明

与 fifo_sync 的区别：本模块只做延迟，不做缓冲；读写两侧必须同速或能整体停顿。

---

## clk_div

**整数分频** · `assets/modules/clk_div.v`

输出分频时钟，偶数分频严格 50% 占空比；仅用于必须输出真时钟的场合。

### 参数

| 参数 | 默认 | 范围 | 说明 |
|------|------|------|------|
| `DIV_N` | `4` | ≥ 2 | 分频比 |
| `CNT_W` | `8` | 满足 2**CNT_W > DIV_N | 计数器位宽 |

### 端口

| 端口 | 方向 | 位宽 | 说明 |
|------|------|------|------|
| `clk_in` | input | 1 | 输入时钟 |
| `rst_n` | input | 1 | 异步复位，低有效 |
| `clk_out` | output | 1 | 分频输出 |

### 时序与资源

- 时序：输出周期 = DIV_N × 输入周期；占空比偶数 50%，奇数差一拍。
- 资源：CNT_W + 1 个触发器。

### 使用条件

- 必须输出真时钟（送外部器件、送硬核）
- DIV_N 为偶数（要 50% 时）

### 禁用条件

- 内部当工作时钟用（应改用 ce_gen）
- 奇数分频要求严格 50%（需双沿，SYN-20 禁止）

### 例化

```verilog
    clk_div
    #(
        .DIV_N                              (8                  ),
        .CNT_W                              (4                  )
    )
    clk_div_inst
    (
        .clk_in                             (clk_100m           ), // 100MHz
        .rst_n                              (rst_n              ),
        .clk_out                            (clk_12m5           )  // output [0 : 0]
    );
```

### 说明

输出时钟必须走时钟网络并单独约束；未约束的分频时钟会带来跨域假象。

---

## ce_gen

**时钟使能产生器** · `assets/modules/ce_gen.v`

在每 DIV_N 拍产生一个单拍使能，替代内部分频时钟，保持单时钟单沿。

### 参数

| 参数 | 默认 | 范围 | 说明 |
|------|------|------|------|
| `DIV_N` | `4` | ≥ 2 | 分频比 |
| `CNT_W` | `8` | 满足 2**CNT_W > DIV_N | 计数器位宽 |

### 端口

| 端口 | 方向 | 位宽 | 说明 |
|------|------|------|------|
| `clk_in` | input | 1 | 工作时钟 |
| `rst_n` | input | 1 | 异步复位，低有效 |
| `ce` | output | 1 | 单拍使能 |

### 时序与资源

- 时序：每 DIV_N 拍一个周期的高电平，与时钟同沿。
- 资源：CNT_W 个触发器 + 1 个比较器。

### 使用条件

- 内部降速、慢速外设访问、低功耗门控
- 后续逻辑都在原时钟域内，用 ce 作为条件

### 禁用条件

- 需要把时钟送给外部器件（用 clk_div）

### 例化

```verilog
    ce_gen
    #(
        .DIV_N                              (100                ),
        .CNT_W                              (7                  )
    )
    ce_gen_inst
    (
        .clk_in                             (clk_sys            ), // 100MHz
        .rst_n                              (rst_sys_n          ),
        .ce                                 (ce_1m              )  // output [0 : 0]
    );
```

### 说明

写法：`if (ce == 1'b1)` 包住要降速的逻辑；不要写成 `always @(posedge clk_out)`。

---

## crc_gen

**参数化 CRC** · `assets/modules/crc_gen.v`

按多项式与位宽参数化，每拍处理 DATA_W 位；内部用位级递推函数展开。

### 参数

| 参数 | 默认 | 范围 | 说明 |
|------|------|------|------|
| `CRC_W` | `16` | 3 ~ 32 | CRC 位宽 |
| `DATA_W` | `8` | 1 ~ 32 | 每拍处理的位数 |
| `POLY` | `16'h1021` | 位宽需等于 CRC_W | 生成多项式（MSB 优先） |
| `INIT` | `{CRC_W{1'b1}}` | 任意 | 初值 |

### 端口

| 端口 | 方向 | 位宽 | 说明 |
|------|------|------|------|
| `clk_sys` | input | 1 | 工作时钟 |
| `rst_sys_n` | input | 1 | 异步复位，低有效 |
| `crc_clr` | input | 1 | 重新装载初值 |
| `din` | input | DATA_W | 输入字 |
| `din_vld` | input | 1 | 输入有效 |
| `crc_o` | output | CRC_W | 当前 CRC |
| `crc_vld` | output | 1 | CRC 已更新 |

### 时序与资源

- 时序：每拍一个 DATA_W 位字，crc_vld 与更新同拍。
- 资源：CRC_W 个触发器 + DATA_W 级异或树（工具会重排为并行结构）。

### 使用条件

- MSB 优先、不做输入/输出反射的标准（CCITT-FALSE、XMODEM、CRC-8 等）

### 禁用条件

- 需要反射的 CRC（如 CRC-32/IBM，需在外层做位反转）
- 需要每拍超过 32 位的吞吐（改并行展开或多级流水）

### 例化

```verilog
    crc_gen
    #(
        .CRC_W                              (16                 ),
        .DATA_W                             (8                  ),
        .POLY                               (16'h1021           ),
        .INIT                               ({CRC_W{1'b1}}      )
    )
    crc_gen_inst
    (
        .clk_sys                            (clk_sys            ), // 100MHz
        .rst_sys_n                          (rst_sys_n          ),
        .crc_clr                            (crc_clr            ), // input [0 : 0]
        .din                                (crc_din            ), // input [DATA_W - 1 : 0]
        .din_vld                            (crc_din_vld        ), // input [0 : 0]
        .crc_o                              (crc_val            ), // output [CRC_W - 1 : 0]
        .crc_vld                            (crc_vld            )  // output [0 : 0]
    );
```

### 说明

已用 CRC-16/CCITT-FALSE 校验："123456789" → 0x29B1；XMODEM 初值 0 → 0x31C3。

---

## rst_sync

**复位同步器** · `assets/modules/rst_sync.v`

异步置位、同步释放；每个时钟域一个实例，保证全设计在同一拍退出复位。

### 参数

| 参数 | 默认 | 范围 | 说明 |
|------|------|------|------|
| `STAGE_N` | `2` | 2 ~ 3 | 释放级数 |

### 端口

| 端口 | 方向 | 位宽 | 说明 |
|------|------|------|------|
| `clk` | input | 1 | 本域时钟 |
| `rst_in_n` | input | 1 | 复位源（异步，低有效） |
| `rst_out_n` | output | 1 | 本域同步复位 |

### 时序与资源

- 时序：约 STAGE_N 拍释放延迟；置位立即生效。
- 资源：STAGE_N 个触发器。

### 使用条件

- 复位源是干净信号（引脚或寄存器输出）
- 同一设计内所有域用同一复位源

### 禁用条件

- rst_in_n 来自组合逻辑
- 在释放路径上再插组合逻辑（重新引入异步）

### 例化

```verilog
    rst_sync
    #(
        .STAGE_N                            (2                  )
    )
    rst_sync_inst
    (
        .clk                                (clk_sys            ), // 100MHz
        .rst_in_n                           (rst_ext_n          ),
        .rst_out_n                          (rst_sys_n          )  // output [0 : 0]
    );
```

### 说明

多复位源（上电、软复位、看门狗）先在顶层或逻辑合并成一个，再进本模块。

---

## 6. 模块级自检

接入一个模块前，逐条确认：

| # | 检查项 |
|---|--------|
| 1 | 参数是否在本文件给出的范围内（尤其 `DEPTH_LOG2` ≥ 2、`CRC_W` ≥ 3） |
| 2 | 时钟与复位是否接对本域（跨域模块两侧各接各的） |
| 3 | 复位是否同源（跨域模块两侧必须同时复位） |
| 4 | 延迟是否已计入接口时序表 |
| 5 | 输出是否被正确消费（`rd_vld` 必须与 `rd_data` 同拍使用） |
| 6 | 未使用的输出是否显式悬空（`()`）而不是漏掉 |
| 7 | 是否需要额外的约束（分频时钟、跨域时钟组） |

## 7. 扩展方式

新增模块时按同一模板写，并回填本文：

1. 文件名与模块名同为小写，一个文件一个模块（`MOD-01`）。
2. 文件头 12 行固定格式（`01-file-format` §A），`Latency` 字段必填。
3. 六个小节顺序固定，`INSTANCE EXAMPLE` 括号留空、行尾注方向与位宽（`MOD-15`）。
4. 所有可变量走 `parameter` 且全大写（`LEX-08`）；确实无法参数化的，在文件头和本文 `说明` 中写清使用条件。
5. 复位分支覆盖全部寄存器（`SYN-04`）；存储阵列除外，但要写注释。
6. 提交前跑一遍结构检查：模块名与文件名一致、`begin/end` 配对、端口在示例中齐全、无未使用声明（`DEC-10`）。

## 与其他部分的接口

- 模块用到的语法约束：`02-syntax-spec`（复位 `SYN-04`、单沿 `SYN-20`、流水 `DM-15`）
- 跨域模块的选择依据：[`03-cdc.md`](03-cdc.md) `CDC-14`
- 这些模块的验证方法：`03-sim-stimulus`（直接激励 + 自检 testbench）
- 上板后用 `fifo_sync.level_o`、错误计数等做观测：[`04-debug.md`](04-debug.md) `DBG-05`
