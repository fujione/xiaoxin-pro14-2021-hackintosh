# 05 · 已知问题与排查

> 排查原则：**先备份**（`config.plist` 与整个 EFI）；改动尽量一次只动一项；出问题先用 U 盘上能用的 EFI 回退。
> 提 Issue 前请附上 `bash scripts/check-status.sh` 的完整输出。

## 0. 常用诊断命令

```bash
# 系统与硬件
sw_vers; system_profiler SPDisplaysDataType | grep -Ei "Chipset|Metal|Resolution"
kextstat | grep -Ei "whatever|amfi|voodoo|itlwm|bluetooth|tgl|virtualsmc|lilu"

# 引导参数与 NVRAM
nvram boot-args
nvram -p | grep -E "csr-active-config|boot-args"

# CPU / 负载
iostat -c 3 -w 1          # us / sy / id 与 load average
top -l 1 -n 10 -o cpu -stats pid,command,cpu,mem,state
pmset -g therm            # 热节流状态（黑苹果通常无真实温度数据）

# 温度 / 频率（需要管理员）
sudo powermetrics --samplers smc,cpu_power -n 1 -i 1000
```

## 1. 发热大、风扇长时间高速、`MTLCompilerService` 高占用（重点）

### 现象

- 机身明显发烫、风扇持续高速；
- 活动监视器里 `MTLCompilerService` 出现十几个实例并长期占用大量 CPU；
- load average 远高于逻辑核数（本机 8 线程）；内核态（sy）占比高。

### 本机实测数据（2026-12-18，供对照）

| 指标 | 实测值 |
|---|---|
| `iostat -c` | us 50~57% / **sy 36~42%** / idle 仅 **7~9%** |
| load average | 14~15（一度更高） |
| `MTLCompilerService` | **12 个实例，合计约 100~130% CPU** |
| 其他高占用 | Electron 应用（Renderer 59% + GPU 17%）、Safari/WebKit 约 14%、Spotlight 约 9% |
| `pmset -g therm` | 无热警告记录，`CPU_Speed_Limit = 100` |
| `machdep.xcpm.mode` | `1`（XCPM 电源管理正常加载） |

### 原因分析

1. **直接原因**：CPU 长时间接近满载 → 功耗高 → 机身热、风扇满转。
2. **最大异常项**：`MTLCompilerService` 是 macOS 的 Metal 着色器编译服务。Tiger Lake 没有 Apple 原生驱动支持，使用的是 WhateverXe 补丁驱动（`AppleIntelTGLCompat`/`AppleIntelTGLGraphics`），在 Tahoe 下部分应用的着色器可能被反复编译、缓存不生效，形成"编译风暴"；同时 GPU 命令提交流程的内核态开销偏高（sy 30~40%）。
3. **黑苹果的温控盲区**：VirtualSMC 没有真实 SMC 传感器数据，`pmset` 读不到温度也不会主动热节流；风扇转速由笔记本 EC 按自身温度传感器控制，macOS 无法介入。所以只要 CPU 忙，风扇就会一直高速。
4. **常见触发者**：Electron 应用（如各种 AI 客户端）、浏览器 GPU 页面、Spotlight 首次索引、外接显示器高刷/高分辨率合成等。

### 现场处理（按顺序）

1. 退出/关闭不用的重渲染应用（浏览器标签页、Electron 客户端），观察 `MTLCompilerService` 是否回落。
2. 关闭 Spotlight 索引（黑苹果上可省大量后台 CPU）：
   ```bash
   sudo mdutil -a -i off      # 关闭；需要搜索时改回 on
   ```
3. 打开低电量模式限制频率（插电也可）：
   ```bash
   pmset -a lowpowermode 1    # 关闭：pmset -a lowpowermode 0
   ```
   或 系统设置 → 电池 → 低电量模式。
4. 确认负载是否真的降下来：`iostat -c 3 -w 1` 的 `id` 是否回升；`uptime` 的 1 分钟 load 是否下降。
5. 若负载已正常但机身仍烫：属于散热硬件问题（进风口遮挡、灰尘、硅脂老化、边充边高负载），与黑苹果适配无关，考虑清灰/垫高/换硅脂。

### 进一步排查

- 用活动监视器按 `% CPU` 排序，记录哪些应用启动时 `MTLCompilerService` 同时升高。
- 确认 WhateverXe / WhateverXe Graphics 与当前 macOS 版本匹配（本仓库对应 26.7.4 / `25G429`）；关注上游 Release Notes。
- `ioreg` 中确认加载的是 `org.b00t0x.WhateverXe`，而不是残留的其它图形补丁。
- 这是补丁驱动的已知类型问题；在上游修复前，主要靠"减少重 GPU 应用 + 关闭 Spotlight + 低电量模式"缓解。

## 2. 卡在 `EXITBS:START`

- 原因：Tiger Lake + 无 UEFI MAT 的机型对 Booter Quirks 敏感。
- 保持仓库中的组合不动：
  - `Booter → Quirks`：`EnableWriteUnprotector=True`、`RebuildAppleMemoryMap=False`、`SetupVirtualMap=True`、`DevirtualiseMmio=False`、`SyncRuntimePermissions=True`、`ProtectUefiServices=False`、`ProtectMemoryRegions=False`、`AvoidRuntimeDefrag=True`、`ProvideCustomSlide=True`
  - `Kernel → Quirks`：`AppleXcpmCfgLock=True`、`AppleXcpmExtraMsrs=True`、`DisableIoMapper=True`
- 如仍卡住：用 U 盘上的原始配置启动，逐项对比你改过什么；不要从"通用模板"里随手复制另一套 Quirks 覆盖。

## 3. 内屏黑屏 / 亮度不可调 / 花屏

| 现象 | 尝试 |
|---|---|
| macOS 接管的瞬间内屏黑（外接可能正常） | 已在 boot-args 中使用 `-wex-tgl-edp-keep`（保留固件显示模式）。去掉该参数可让 macOS 自己选色深，对比是否更稳定 |
| 启动后花屏/显存不足 | 确认 boot-args 有 `-igfxdvmt`，DeviceProperties 有 `framebuffer-patch-enable=1` + `framebuffer-stolenmem=03C00000`（60MB DVMT）+ `AAPL,GfxYTile=1` |
| 亮度滑块无效 | 确认 `SSDT-PNLF.aml` 已启用（`ACPI → Add` 中为 True） |
| 外接显示器花屏/不识别 | 优先用 Type-C/DP 直连并等几秒重新插拔测试；保留 `-allow3d -disablegfxfirmware`；仍不行抓 `WhateverXe` / `IGFB` 日志到 Issue |

## 4. 无线网（Wi-Fi）异常

- 确认 `ForbiddenItlwm` 已加载，且**没有**同时启用 `AirportItlwm` 或 `itlwm`（本仓库对应条目为禁用）。
- 升级 macOS 前必须移除 `-btleadv`（及 AWDL 相关参数），否则增量更新可能失败。
- 查看是否被识别：
  ```bash
  kextstat | grep -i forbidden
  ioreg -l -w0 | grep -i "BTLEAdvHookRouted"
  ```
- 免驱动集成方案基于上游测试范围；若 macOS 小版本更新后失效，等上游发布对应构建并替换 `ForbiddenItlwm.kext` / `BTLEAdvFixup.kext`。

## 5. 蓝牙异常

- 当前使用**内置 AX201 蓝牙**（USB `8087:0026`），不需要外接适配器。
- 先确认驱动与固件：
  ```bash
  kextstat | grep -Ei "IntelBluetoothFirmware|BlueToolFixup|BTLEAdvFixup"
  ioreg -p IOUSB -l -w0 | awk '/Bluetooth USB Host Controller/{f=1} f' | grep -E "idVendor|idProduct|FirmwareLoaded" | head -3
  ```
  应看到 `idVendor = 32903`（`0x8087`）、`idProduct = 38`（`0x0026`）、`"FirmwareLoaded" = Yes`；不是 `Yes` 就重启一次，仍不行检查三个 kext 是否全部启用。
- `IntelBTPatcher` 必须保持禁用（与 `BTLEAdvFixup` 互斥，同时启用会导致 Lilu panic）；不要额外加载其它蓝牙注入 kext（如旧版 `BrcmPatchRAM` / `IntelBTPatcher`）。
- 系统信息显示 `THIRD_PARTY_DONGLE`、`Vendor ID 0x004C` 是 `BlueToolFixup` 伪装显示，属于正常现象，不是检测到了外接蓝牙。
- 配对异常：在 系统设置 → 蓝牙 里删除旧配对记录后重连；Wi-Fi 与蓝牙共用 AX201 射频，AWDL / 隔空投送活跃时偶发握手慢，稍等重试。

## 6. 触控板 / 键盘

- 确认 `VoodooI2C`、`VoodooI2CHID`、`VoodooGPIO`、`VoodooInput` 全部加载，`SSDT-TPD0.aml` 已启用。
- 若系统升级后触控板失灵，可临时在 boot-args 加 `-vi2c-force-polling` 测试（本机当前配置未使用该参数）。
- 键盘由 `VoodooPS2Controller` 驱动。

## 7. 睡眠 / 唤醒

- 未验证通过，**当前不建议依赖睡眠**。
- 如测试：保存工作后合盖 1–2 分钟再打开，观察是否唤醒、是否花屏/重启。失败则用 U 盘 EFI 恢复并反馈日志：
  ```bash
  /usr/bin/log show --last 3m --style compact --predicate 'process == "kernel"' | tail -n 80
  ```

## 8. 声音异常

- `kextstat | grep -i voodoohda` 应能看到 `VoodooHDA_BL`。
- 系统设置 → 声音 → 输出/输入 手动切换设备；外接耳机后需要等待几秒重新识别。
- 不要同时安装其他版本的 VoodooHDA / AppleALC。

## 9. 如何反馈问题

1. 运行 `bash scripts/check-status.sh > status.txt`，检查无个人隐私（脚本只输出系统与驱动信息）后附到 Issue。
2. 描述：现象、复现步骤、最近改过什么、是否从 U 盘引导仍能复现。
3. 如需贴 `config.plist`，**请先确认已清空 SMBIOS**（序列号/UUID/ROM）。
