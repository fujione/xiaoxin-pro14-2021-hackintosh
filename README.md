# 联想小新 Pro 14 2021（Tiger Lake）黑苹果 · OpenCore 标准化配置

![macOS](https://img.shields.io/badge/macOS-26.7.4%20(25G429)-blue) ![OpenCore](https://img.shields.io/badge/OpenCore-1.0.8-2f6f44) ![SMBIOS](https://img.shields.io/badge/SMBIOS-MacBookPro16%2C2-8a2be2) ![License](https://img.shields.io/badge/License-MIT%20%2F%20%E4%B8%89%E6%96%B9%E5%BC%80%E6%BA%90-yellow)

> 联想小新 Pro 14 2021（Intel 版，`82GH`）i5-1135G7 / Iris Xe 核显的 OpenCore 引导配置、安装手册与排错记录。
> 从 Windows 端构建 EFI → macOS 安装 → 日常调优的完整过程都整理在这里，**可复现、可核对、可提 Issue**。
>
> ⚠️ 新手先看 [开始之前](#开始之前必读)：**不要直接套用仓库里的 EFI 就去装，必须先替换 SMBIOS**。

---

## 这台机器是什么

| 项目 | 规格 | 备注 |
|---|---|---|
| 机型 | 联想小新 Pro 14 2021（Intel），MTM `82GH` | 仅适配此型号 |
| BIOS | `FJCN65WW` | DVMT 固定 60MB，无 UEFI MAT |
| CPU | Intel Core i5-1135G7（Tiger Lake-U，4C/8T，2.4–4.2GHz） | 通过 Emulate 模拟为 Ice Lake `0x000706E5` |
| 核显 | Intel Iris Xe Graphics 80EU（`8086:9A49`） | 由 WhateverXe 补丁驱动，Metal 2 |
| 内存 | 16GB（板载） | 不可扩展 |
| 硬盘 | SK Hynix BC711 512GB NVMe（`1C5C:1639`） | 原生免驱 |
| 无线网卡 | Intel Wi-Fi 6 AX201（CNVi，`8086:A0F0`） | ForbiddenItlwm + BTLEAdvFixup |
| 蓝牙 | 内置 **Intel AX201 蓝牙**（USB `8087:0026`）已启用可用 | `IntelBluetoothFirmware` + `BlueToolFixup` + `BTLEAdvFixup` |
| 声卡 | Realtek ALC287（HDA `8086:A0C8`） | VoodooHDA_BL |
| 触控板 | I2C HID（`\_SB.PC00.I2C1.TPD0`，GPIO `INT34C5`） | VoodooI2C + VoodooI2CHID + `SSDT-TPD0` |
| 内屏 | 2240×1400 eDP | 支持亮度调节（`SSDT-PNLF`） |
| 系统 | macOS Tahoe **26.7.4**（`25G429`） | 以实测版本为准 |

完整硬件/PCI 信息见 **[docs/01-hardware.md](docs/01-hardware.md)**。

---

## 当前状态（2026-12-24 实测）

| 功能 | 状态 | 说明 |
|---|---|---|
| 内屏显示 / 亮度 | ✅ 可用 | `SSDT-PNLF` + WhateverXe |
| 外接显示器（Type-C / DP） | ✅ 可用 | 实测 4K 外接屏 4096×2304 @100Hz（含 HiDPI override） |
| Metal 图形加速 | ✅ 可用 | Metal 2；补丁驱动下存在已知高占用问题，见 [docs/05](docs/05-troubleshooting.md) |
| 触控板 / 手势 | ✅ 可用 | VoodooI2C 轮询/中断已在配置中处理 |
| 键盘 | ✅ 可用 | VoodooPS2Controller |
| 扬声器 / 耳机孔 / 麦克风 | ✅ 可用 | ALC287 via VoodooHDA_BL |
| Wi-Fi | ✅ 可用 | ForbiddenItlwm 0.8.0 |
| 蓝牙 | ✅ 可用 | 内置 AX201（USB `8087:0026`，`FirmwareLoaded=Yes`），无需外接适配器（见 docs/04） |
| AirDrop / 接力 | ⚠️ 已配置、未复测 | 依赖 `-btleadv` 与内置蓝牙 / AWDL 补丁 |
| USB 端口 | ✅ 已定制 | USBToolBox + `UTBMap.kext`（TXHC 2 口 + XHCI 6 口） |
| 睡眠 / 唤醒 | ⚠️ 未验证 | 未调通前请勿合盖长期放置 |
| 指纹 / Intel SST 数字麦 | ❌ 不支持 | 这是硬件/驱动层面限制 |
| Windows 双系统 | ✅ 保留 | 迁移 EFI 时**严禁覆盖 `EFI/Microsoft`** |

---

## 开始之前（必读）

1. **仅适用于同型号机器**。其它小新/ThinkBook 即使同为 Tiger Lake，也需要重新生成 `SSDT-EC/USBX/PLUG/TPD0` 与 `UTBMap.kext`，不能直接用。
2. **必须先替换 SMBIOS，禁止复用别人生成的序列号**。本仓库 `EFI/OC/config.plist` 中 `PlatformInfo → Generic` 的 `SystemSerialNumber / MLB / SystemUUID / ROM` 已清空。请用 [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) 为 `MacBookPro16,2` 生成一套**只属于你**的信息后填入；`ROM` 可填网卡 MAC（6 字节）。
   - 复用他人 SMBIOS 可能导致 iMessage / App Store 异常，甚至被 Apple 封禁。
3. **风险自担**：刷机、改分区、改 BIOS 均可能导致数据丢失或无法开机。先备份数据，准备 Windows 下可回退的启动方式（U 盘）。
4. 本项目仅用于个人学习、研究与设备复用，请遵守你所在地区的法律与 Apple 软件许可条款，不用于商业分发。

---

## 仓库结构

```text
.
├── README.md                  # 你在这里
├── docs/                      # 标准化文档
│   ├── 01-hardware.md         # 硬件规格与 PCI 清单
│   ├── 02-bios.md             # BIOS 设置要点
│   ├── 03-install.md          # 制作 U 盘 → 安装 macOS
│   ├── 04-post-install.md     # 驱动收尾 / 蓝牙 / 声卡 / HiDPI / 迁移硬盘引导
│   ├── 05-troubleshooting.md  # 已知问题与排查（含发热专题）
│   └── 06-faq.md              # 常见问题
├── EFI/                       # 已脱敏的 OpenCore 引导文件（填入自己的 SMBIOS 后使用）
│   ├── BOOT/BOOTx64.efi
│   └── OC/
│       ├── ACPI/              # SSDT-EC / SSDT-PLUG / SSDT-PNLF / SSDT-TPD0 ...
│       ├── Drivers/           # OpenRuntime / OpenCanopy / HfsPlus / ResetNvramEntry
│       ├── Kexts/             # 全部驱动（版本见 NOTICE.md）
│       ├── Resources/         # OpenCanopy 主题（GoldenGate）
│       ├── Tools/OpenShell.efi
│       ├── OpenCore.efi       # OpenCore 1.0.8 (RELEASE)
│       └── config.plist       # 已清空 SMBIOS 的配置
├── extras/
│   └── hidpi-override-mi-monitor/  # 小米 4K 显示器 HiDPI 覆盖文件（可选）
├── scripts/
│   ├── check-status.sh        # 一键体检（装完/报 Issue 前先跑它）
│   └── backup-efi.sh          # 备份本机 EFI 分区
├── NOTICE.md                  # 第三方 kext 来源、版本与许可
├── CHANGELOG.md
└── LICENSE
```

---

## 快速开始

1. **生成 SMBIOS**：`GenSMBIOS` → 选 `MacBookPro16,2`，把生成的 `Serial / MLB / UUID` 填进 `EFI/OC/config.plist`，`ROM` 填 6 字节 MAC。
2. **制作安装 U 盘**：按 [docs/03-install.md](docs/03-install.md) 写入 macOS 26 恢复镜像，把仓库的 `EFI/` 放到 U 盘根目录。
3. **BIOS 设置**：按 [docs/02-bios.md](docs/02-bios.md) 关闭 Secure Boot 等（本机 DVMT 固定 60MB，无需改）。
4. **从 U 盘启动安装**：OpenCanopy 菜单 → 安装 macOS → 首次进入桌面。
5. **安装显卡驱动包**：按 [docs/04-post-install.md](docs/04-post-install.md) 安装上游 `WhateverXe-Graphics-0.4.6.pkg` 并重启。
6. **收尾与迁移**：配置 HiDPI（可选），将 EFI 迁到硬盘 ESP（备份并保留 `EFI/Microsoft`）。
7. **验证**：运行 `bash scripts/check-status.sh`，对照下方"状态"确认。

---

## 关键配置摘要

| 配置项 | 值 | 作用 |
|---|---|---|
| `PlatformInfo → Generic → SystemProductName` | `MacBookPro16,2` | 匹配 10 代移动平台的最低要求机型 |
| `Kernel → Emulate → Cpuid1Data/Mask` | `E5060700…` / `FFFFFFFF…` | 把 Tiger Lake CPUID 伪装成 Ice Lake |
| `NVRAM → csr-active-config` | `03080000` | WhateverXe 必须（加载 /Library/Extensions 补丁驱动） |
| `boot-args` | `keepsyms=1 debug=0x100 -allow3d -disablegfxfirmware -igfxdvmt -wex-tgl-edp-keep -btleadv -itlawdlanybuild` | 核显 + Wi-Fi/AWDL + 排错参数 |
| `DeviceProperties → PciRoot(0x0)/Pci(0x2,0x0)` | `AAPL,GfxYTile=1`、`framebuffer-patch-enable=1`、`framebuffer-stolenmem=03C00000`（60MB DVMT） | 解决 60MB DVMT 下的显存分配 |
| `Booter → Quirks` | `EnableWriteUnprotector`、`SetupVirtualMap`、`SyncRuntimePermissions`、`AvoidRuntimeDefrag`、`ProvideCustomSlide` 等 | 解决 Tiger Lake 的 `EXITBS:START` 卡死 |
| `Kernel → Quirks` | `AppleXcpmCfgLock`、`AppleXcpmExtraMsrs`、`DisableIoMapper` | 电源管理 / VT-d |

> 图中的参数均为**本机实测通过**的组合，修改前请先备份 `config.plist`。

### 驱动栈一览

| 模块 | 驱动（版本） |
|---|---|
| 图形 | `Lilu 1.7.2` → `WhateverXe 0.9.0` + `AMFIAnchor 0.1.2` / `AMFIAnchorInjector 1.0.0`（系统侧：`WhateverXe-Graphics 0.4.6`） |
| SMC / 电源 | `VirtualSMC 1.3.8` + `SMCProcessor` + `SMCBatteryManager`，`CPUFriend 1.3.0` + `CPUFriendDataProvider 1.0.1` |
| 输入 | `VoodooPS2Controller 2.3.7`，`VoodooI2C 2.9.1` + `VoodooI2CHID 1` + `VoodooInput 1.1.7` |
| 网络 | `ForbiddenItlwm 0.8.0`，`BTLEAdvFixup 0.9.14`，`IntelBluetoothFirmware 2.5.4`，`BlueToolFixup 2.7.2` |
| 存储 / 杂项 | `NVMeFix 1.1.3`，`ECEnabler 1.0.6`，`RestrictEvents 1.1.6`，`USBToolBox 1.2.0` + `UTBMap 1.1`，`VoodooHDA_BL 3.7.1` |

版本、来源链接与许可说明见 **[NOTICE.md](NOTICE.md)**。

---

## 已知问题

- **发热与 `MTLCompilerService` 高 CPU**：Tiger Lake 补丁核显驱动在 Tahoe 下可能出现 Metal 着色器反复编译，导致 `MTLCompilerService` 多实例持续占用、内核态 CPU 升高、机身发热、风扇高速；且黑苹果下 macOS 读不到真实 SMC 温度，不会主动热节流。缓解与排查见 **[docs/05-troubleshooting.md](docs/05-troubleshooting.md)**。
- **蓝牙**：使用内置 AX201 蓝牙（USB `8087:0026`），由 `IntelBluetoothFirmware 2.5.4` + `BlueToolFixup 2.7.2` + `BTLEAdvFixup 0.9.14` 驱动，无需外接适配器；`IntelBTPatcher` 必须保持禁用（与 `BTLEAdvFixup` 互斥）。系统信息里的 `THIRD_PARTY_DONGLE` / VID `0x004C` 是 BlueToolFixup 伪装显示，并非外接设备（详见 docs/04）。
- **睡眠 / 唤醒**：尚未完整验证。
- **升级 macOS 前**：ForbiddenItlwm 官方要求**先移除 `-btleadv` 等 AWDL 参数**再更新，避免增量更新失败；WhateverXe 与系统版本强相关，升级大版本前先看上游 Release Notes 并备份 EFI。

---

## 反馈与贡献

- 装完/出问题先跑 `bash scripts/check-status.sh`，把输出贴到 Issue。
- Issue 模板已内置（`.github/ISSUE_TEMPLATE/`）；欢迎提交同型号的兼容性反馈与文档改进 PR。
- 修改配置前请新建分支，**不要提交自己的真实 SMBIOS**。

---

## 致谢

本配置站在许多开源项目的肩膀上：Acidanthera（Lilu / VirtualSMC / WhateverGreen 系）、[b00t0x/WhateverXe](https://github.com/b00t0x/WhateverXe)、[retropineaple/ForbiddenItlwm](https://github.com/retropineaple/ForbiddenItlwm)、OpenIntelWireless、VoodooI2C / VoodooPS2 / VoodooHDA 社区、USBToolBox、Dortania 指南等。完整列表见 [NOTICE.md](NOTICE.md)。

## 免责声明与许可

- 文档与脚本部分采用 [MIT License](LICENSE)；`EFI/` 中第三方 kext、二进制与主题文件的版权归各上游作者，遵循各自许可（见 [NOTICE.md](NOTICE.md)）。
- 本仓库不对任何设备损坏、数据丢失或账号问题负责；使用即表示你已理解并承担风险。

---

### English summary

OpenCore 1.0.8 EFI and step-by-step documentation for running macOS Tahoe 26.7.4 on the **Lenovo XiaoXin Pro 14 2021 (Intel, i5-1135G7 / Iris Xe)**. SMBIOS fields in `EFI/OC/config.plist` are intentionally blanked — generate your own `MacBookPro16,2` identity with GenSMBIOS before use. Read [docs/03-install.md](docs/03-install.md) and [docs/05-troubleshooting.md](docs/05-troubleshooting.md) first.
