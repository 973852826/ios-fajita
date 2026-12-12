# equuleus（小米8屏幕指纹版 / M1807E8A）iOS 移植适配清单

> 基座仓库：`edi194/ios-fajita`（一加 6T / fajita，SDM845）。
> 真机：小米8UD **equuleus**，SDM845，fastboot `product: equuleus`，型号 M1807E8A。
> 内核：`xnu/kernel.development.sweet`（Mach-O arm64，17.3MB，fajita 基座，已编出）。

## 1. 已核对板级参数（来自原厂 boot.img / DTB）

### 1.1 SoC / 板型匹配
| 项 | 值 | 来源 |
|---|---|---|
| SoC | Qualcomm SDM845 | DTB compatible `qcom,sdm845` |
| `qcom,msm-id` | `0x141 0x20001`（v2.1） | 真机 DTB #0 |
| `qcom,board-id` | `0x47 0x00` | 真机 DTB #0 |
| 匹配 DTB | `dipper0.dtb`（Equuleus P1 v2.1） | msm-id + board-id 双匹配 |
| 备选 Equuleus DTB | 23 MP v2 / 27 P0 v2 / 31 P0 v2.1 / 45 MP v2.1 / 54 P1 v2 | board-id 不同，仅参考 |

### 1.2 内存 / 显存（cont_splash）
| 项 | 值 | 备注 |
|---|---|---|
| cont_splash 基址 | `0x9d400000` | 与 fajita 相同 |
| cont_splash 大小 | `0x02400000`（36 MiB） | 与 fajita 相同 |
| FB 块基址 | `0x9c000000`（32 MiB 块） | FB_OFFSET = 0x1400000 |
| 预留区 | 0x85700000 起，hyp/xbl/qsee/camera/adsp/modem/slpi 等 | 见 reserved-memory 节点 |
| 4G 以上可用 RAM | 需在真机 live FDT 实测（fajita 为 0x100000000 起 5.95GiB） | 待 ABL 引导后读 |

### 1.3 屏幕 / 触摸
| 项 | 值 | 来源 |
|---|---|---|
| 面板候选 | 1080×2248（0x438×0x8C8）为主；另有 1440×2560 备选 | DTB panel timings |
| 触摸 IC | **Atmel mXT640U**，I2C 地址 `0x4a`，总线 `i2c@a98000` | DTB `atmel_mxt_ts_640u@4a` |
| 触摸 SDA/SCL | GPIO33 / GPIO34（function qup14，2 mA，bias-disable 无内部上下拉） | pinctrl-0 `<0x95>` |
| 触摸 IRQ GPIO | GPIO31 `<0x2e 0x1f 0x2008>`（active-low edge） | atmel,irq-gpio |
| 触摸 RESET GPIO | GPIO32 `<0x2e 0x20 0x00>`（高电平释放复位） | atmel,reset-gpio |
| 触摸 VIO/板级电源 | GPIO23（`disp_vddio_vreg`，active high）；VDD = PM8998 L28（1.8V） | DTB vddio/vdd-supply |
| 触摸固件 | `mXT640U2000.fw` + `mxt_640u_gov_config.fw` | DTB |
| 候选触摸 | FocalTech `st_fts_e8.ftb` @0x49（同总线，另一版本） | DTB fts@49 |
| 屏下指纹 | Goodix `@a9c000`，IRQ `<0x2e 0x79 0x00>`（非触摸） | DTB |

### 1.4 PMIC / 按键
| 项 | 值 | 来源 |
|---|---|---|
| PMIC | **PM8998**，SPMI `@c440000` | DTB `qcom,spmi-pmic-arb` |
| 电源键 | pon_1，`linux,code=0x74`（KEY_POWER） | qcom,qpnp-power-on |
| 音量+ | pon_2，`linux,code=0x72`（KEY_VOLUMEUP） | qcom,pon-type=0x01 |
| 音量- | pon_3，`linux,code=0x73`（KEY_VOLUMEDOWN） | qcom,pon-type=0x03 |

### 1.5 串口 / 存储
| 项 | 值 | 来源 |
|---|---|---|
| 调试串口 | 原厂 Android：`ttyMSM0` 115200，earlycon `msm_geni_serial,0xA84000`；iOS 内核 cmdline 走 `serial=3` 选串口（地址由 shim/内核硬编码），真机若无串口输出再核对 serial 编号与 UART 地址 | boot cmdline / DTB |
| UFS | `ufshc@1d84000`（SDM845 通用） | shim/ufs.c |
| boot 头 | v1，页 4096，内核 0x8000，ramdisk 0x1000000 | phone/boot.img |

## 2. 适配缺口（相对 fajita 基座要改的点）

> 真机规格：**6GB LPDDR4X + 128GB UFS**（用户确认）；面板 1080×2248（402ppi）。

### 2.1 设备参数文件（✅ 已落盘 2026-12-12）
产物：`repo/tools/dipper.env`（人工核对版），并已覆盖回 `repo/tools/fajita.env`（build 真正读取的模板）；
fajita 原值备份为 `repo/tools/fajita.env.orig`。引擎 build 时会从 `fajita.env` 重新生成 `dipper.env`，自动项覆盖、其余沿用模板。

已写入 equuleus 值：
- [x] FB_BASE / FB_SIZE / FB_BLOCK / FB_OFFSET：与 fajita 相同（`0x9d400000` / 36 MiB / `0x9c000000` / `0x1400000`），沿用；
- [x] 面板分辨率/stride：1080×2248，stride 4320（bpp 32，a8r8g8b8）；
- [x] 触摸：I2C `0xa98000`（QUPv3 wrapper1 slave6）、地址 `0x4a`、IRQ GPIO 31、RESET GPIO 32、SDA/SCL GPIO33/34、VIO GPIO 23、VDD LDO 28（Atmel mXT640U）；
- [x] 按键：PMIC pon 映射（电源 0x74 / 音量+ 0x72 / 音量- 0x73）；
- [x] DTB 默认：`dtb/boot_unpacked/dipper0.dtb`；
- [x] RAM_HIGH：6GB 版，BASE `0x100000000`，SIZE 临时 `0x80000000`（约 2 GiB）；**真机 live FDT 读 memory 节点 size 后回填**。

### 2.2 引导镜像 / shim（✅ 帧缓冲尺寸已同步；✅ 离线打包链路已跑通）
- [x] `shim/console.h`：FB_H 2340→2248（FB_W/STRIDE/BASE 不变）；
- [x] `shim/loader.c`：Video 字段取自 console.h，随上一项生效；
- [x] `tools/mkadt.py`：FB_H 2340→2248；GICD/GICR/UFS/IMEM 为 SDM845 通用值；
- [x] 早期 fb 调试补丁 `0010`/`0012`：EARLY_HEIGHT 2340→2248；
- [x] 显示补丁 `0061`：fLogicalH/fOffY/注释 2340→2248；
- [x] **离线打包验证（2026-12-12）**：`tools/build-fajita.sh` 全链路跑通，产物 `repo/shim/out/shim-boot.img`（86,695,936 字节 ≈ 82.68 MiB），payload/ramdisk 86,186,160 字节（82.19 MiB），解包校验 ramdisk==payload.bin，header v1（stock fajita 布局），kernel/ramdisk 偏移符合 build.sh v1 分支。本次 GMU/SQE/zap 固件已进入 gmem（`verify-gmem.sh` 校验 mdt/b02 与分片逐字节一致）；
- [ ] **镜像体积超 boot 分区（待真机阶段决策）**：shim-boot.img ≈ **82.68 MiB**，payload ≈ 82.19 MiB（内核 16.54 + gmem 0.20 + arena 64 + pte 2），而 boot 分区仅 64 MiB。arena 64 MiB 是 Metal 客户端缓冲池（启动后 UI 需要，不能离线随意裁剪）。可选方向：① 先用 `fastboot boot` 内存引导不落分区；② 按真机分区裁剪 arena/pte；③ 扩大 boot 分区。**当前阶段不刷**；
- [ ] 待真机：ABL 对 boot 头版本/DTB 布局的接受情况；显存/splash 保留区是否被固件改写；
- [ ] 串口 earlycon `0xA84000` 写入 shim/boot 命令行（核对现有 cmdline 是否已带）。

### 2.3 内核 / 驱动层（XNU 侧，硬编码在补丁里）— Atmel 驱动待真机协议校准
- [ ] **触摸驱动最大缺口**：补丁仅支持 Goodix(`TOUCH_GOODIX=1`) 和 FocalTech(`TOUCH_FTS=2`)，**完全没有 Atmel/mXT640U 驱动**。真机主触摸是 Atmel @0x4a（FTS @0x49 为备选版本）。
  - 总线/时钟差异：触摸在 wrapper1 slave6（`a98000`，se-clk ID 0x68=104），mainline `gcc-sdm845.c` 对应 **RCG(cmd_rcgr)=0x18738**、branch halt/BCR=**0x18734**；GCC_VOTE `0x5200c`（wrapper1 AHB）沿用。现有框架用 wrap1_s1（RCG 0x18148/BCR 0x18144），0090 RMI4 用 wrap1_s4（0x184d8/0x184d4），表已用这两条反证正确；
  - maXTouch 对象协议（PDT 扫描、T6 命令/状态、T8 采集、T9 多指上报包的 x/y 偏移与 status 位）必须上电后读真机 PDT/上报帧校准，本地无法确定；
  - **Atmel 分支落地对照表**（现有 0060 框架硬编码 → 真机值；时钟/GPIO 在补丁 `#define` 里，改 env 不生效）：

    | 项 | 现有框架（fajita） | equuleus 真机 |
    |---|---|---|
    | SE/I2C 基址 `TOUCH_SE_PA` | `0xa84000` | `0xa98000` |
    | RCG `TOUCH_RCG` | `0x18148`（wrap1_s1） | `0x18738`（wrap1_s6） |
    | branch halt/BCR | `0x18144`（branches 末项） | `0x18734` |
    | SDA/SCL GPIO | 6 / 7 | 33 / 34 |
    | IRQ GPIO | 9 | 31 |
    | RESET GPIO | 8 | 32 |
    | VIO/板级电源 GPIO | 90（VDD） | 23（VIO；VDD 走 PM8998 L28） |
    | 探测从地址 | Goodix `0x5d` / FTS `0x38` | Atmel `0x4a`（备选 FTS `0x49`） |
    | 驱动函数 | `touch_goodix` / `touch_focaltech` | 新增 `touch_atmel`（maXTouch 对象协议） |

  - 0090 RMI4 补丁、0098 RMI2 为 fajita 专有分支（2340/0x20/GPIO125 等），未在 equuleus 启用，暂不改动。
- [ ] PMIC 按键驱动 `0089`：按 SPMI PPID 探测，equuleus pon 键映射需真机 keyprobe 确认；
- [x] **Adreno 630 GPU 固件（已离线收集，待真机验证）**：来源为云主机 `eq/rootfs.ext4` 的 `/usr/lib/firmware/qcom/` 一套合并 ELF（与本地 `D:\equuleus-linux\hackios\a630.tar.gz` 同源）。本机/云主机均无完整 MIUI vendor 镜像，boot 分区只含内核+DTB、不含 GPU fw。产物在 WSL `~/gpu-fw/`，备份 `mi8-ios/gpu-fw/`（不进 git）：
  - `a630_gmu.bin` **32768B**（与原厂记录一致）；
  - `a630_sqe.fw` **31980B**（原厂记录 32136B，版本略有出入，待真机核对）；
  - `a630_zap.mdt` **6684B** + `a630_zap.b02` **1968B**（由合并 ELF 离线重建原厂 MDT 分片）。
  - 拆分依据：合并 ELF 共 3 个 phdr —— NULL / HASH(0x1988B) / PT_LOAD(0x7b0B, paddr 0x5000, reloc)；`mdt` = ELF 头+phdr 表+HASH 段，`b02` = PT_LOAD 段。重建脚本 `lib/split-zap.sh`，校验脚本 `lib/verify-zap.sh`（ELF32 LE、phnum 3、LOAD 跨度 0x1000 ≤ 0x2000 carve-out）。
  - **遗留风险**：zap 分片是离线重建、非原厂 mdt 原件；Secure world `INIT_IMAGE`/`AUTH_AND_RESET` 对 HASH 段完整性的校验，需真机启动后看 stage 7c（`zap=1`）日志确认。SQE 与 GMU/zap 的固件版本一致性也待真机核对。
- [ ] UFS / 存储读取、USB（dwc3 `a600000`）后续适配；
- [ ] 内核当前为 fajita 设备树配置，需补 equuleus 板级描述。

### 2.4 待真机实测（本地无法确定）
- [ ] 4G 以上可用 RAM 区间与大小（live FDT memory 节点，6GB 版 high 段预计到 0x180000000 之前）；
- [ ] 实际点亮面板分辨率与 bpp；
- [ ] ABL 对 boot 头版本/DTB 布局的接受情况；
- [ ] 显存/splash 保留区是否被固件改写；
- [ ] Atmel PDT 对象表、T9 上报帧格式（RCG/BCR 偏移已定为 0x18738/0x18734，待真机时钟使能后复核）。

### 2.5 真机内存引导探活记录（2026-12-12，首次 `fastboot boot`）
- 镜像 `shim-boot.img` 86,695,936 字节（≈82.68 MiB），sha256 `271D0DC25BB9BFC8AB425AA33AC2ED3404E9743ABABF9EAC29345C7A857DC897`。**仅内存引导、未刷写任何分区**（`fastboot boot` 不落盘）。
- fastboot 侧：`Sending 'boot.img' (84664 KB) OKAY 2.047s`、`Booting OKAY 0.069s` —— bootloader（xnuloader）接受了镜像并交出控制权；内存引导不受 64 MiB 分区容量限制，下载阶段未报错。
- 引导后约 25 s：设备脱离 fastboot；`adb devices` 空，USB 总线无 Android/ADB/9008 设备；随后自动复位回到 fastboot（`91a0bd02`）。
- **判断**：内核早期未能跑起来（panic 或卡死 → 看门狗/复位回 bootloader）。与离线预判卡点一致：内存 high 段仍是占位值、UFS 根挂载链路未通、GPU zap 固件未真机验证、USB 未适配。
- **诊断缺口**：本机无 TTL 串口线、adb 不通，电脑侧抓不到内核停在哪一行。下一步需接串口（ttyMSM0 `0xA84000`，115200）或目视面板早期日志，定位首个失败阶段（GIC/时钟/UFS/GPU zap）。
- 设备已安全回到 fastboot，未对分区做任何改动。

## 3. 安全约束
- 适配完成前**不要刷镜像**：会擦 userdata，且板级未接通大概率不亮屏；
- 小米 ABL 不支持 `fastboot fetch`；MIUI Recovery 仅 sideload，`adb shell` 被关闭，分区读取需从原厂 ROM 包解包；
- 手机当前 bootloader 名 `xnuloader`（非原厂 ABL），读不出原厂分区变量。

## 4. 本地文件位置
- 原厂 boot：`phone/boot.img`（45.3MB，v1，64 DTB）
- 匹配 DTB：`repo/dtb/boot_unpacked/dipper0.dtb`；反编译 `dtb/eq0/equuleus-p1-v2.1.dts`
- 全量 DTS 缓存：`dtb/dipper.dts`
- 内核产物：`xnu/kernel.development.sweet`、`xnu/buildtree/buildtree.tgz`、`xnu/kdk-libs/`
- 排查脚本：`lib/probe-dtb.sh`、`probe-eq-dtb.sh`、`parse_boot.py`、`parse_fdt.py`、`count_fdt.py`
