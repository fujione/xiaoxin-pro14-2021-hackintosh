# 01 · 硬件规格与系统信息

> 以下数据来自本机实测（macOS 26.7.4 / `system_profiler` / `diskutil` / `ioreg` / `kextstat`），2026-12-24 核对。

## 整机

| 项目 | 规格 |
|---|---|
| 品牌 / 型号 | 联想小新 Pro 14 2021（Intel 版），MTM `82GH` |
| BIOS | `FJCN65WW`（未修改隐藏项；DVMT 固定 60MB；无 UEFI MAT 支持） |
| CPU | Intel Core i5-1135G7 @ 2.40GHz（Tiger Lake-U，4 核 8 线程，最高 4.2GHz，原生 CPUID `0x000806C1`） |
| CPU 伪装 | OpenCore `Kernel → Emulate`：CPUID 模拟为 Ice Lake `0x000706E5` |
| 内存 | 16GB（板载 LPDDR4x，不可扩展） |
| 核显 | Intel Iris Xe Graphics 80EU（`8086:9A49`），动态显存报告 1536MB，Metal 2 |
| 硬盘 | SK Hynix BC711 512GB NVMe（`1C5C:1639`），标准 NVMe 模式（非 VMD/RAID） |
| 无线网卡 | Intel Wi-Fi 6 AX201（CNVi，`8086:A0F0`） |
| 内置蓝牙 | Intel AX201 蓝牙（`8087:0026`，蓝牙部分在内部 USB 总线上枚举）——**已启用并可用** |
| 声卡 | Realtek ALC287（HDA 控制器 `8086:A0C8`） |
| 触控板 | I2C HID：`\_SB.PC00.I2C1.TPD0`，GPIO 中断 `INT34C5` |
| 内屏 | 2240×1400 eDP |
| 接口 | 2× Type-C（雷电 4）、1× USB-A 3.2、3.5mm 音频 |

## 磁盘分区（diskutil，十进制显示）

| 分区 | 大小 | 内容 |
|---|---|---|
| `disk0s1` | 272.6MB | EFI 系统分区（含 Windows `EFI/Microsoft`，**不可删除**） |
| `disk0s2` | 16.8MB | Microsoft Reserved |
| `disk0s3` | 171.8GB | Windows-SSD（C 盘） |
| `disk0s4` | 233.7GB | Data（D 盘，NTFS） |
| `disk0s5` | 106.3GB | 容器 `disk1`：`Macintosh HD` + `Macintosh HD - 数据`（APFS） |

> 分区大小会随安装/调整而变化，上表为本机当前值。安装 macOS 时**只能操作空闲空间/新建 APFS 分区**，不要碰 Windows 两个数据分区和原 EFI 分区里的 `EFI/Microsoft`。

## 系统与引导

| 项目 | 值 |
|---|---|
| macOS | 26.7.4（Build `25G429`，Tahoe） |
| Darwin | 25.6.0（x86_64） |
| OpenCore | 1.0.8（RELEASE） |
| SMBIOS | `MacBookPro16,2`（仓库内已清空序列号等信息） |
| `csr-active-config` | `03080000`（`0x803`） |
| `boot-args`（config.plist） | `keepsyms=1 debug=0x100 -allow3d -disablegfxfirmware -igfxdvmt -wex-tgl-edp-keep -btleadv -itlawdlanybuild` |

> 本机 NVRAM 中还临时追加过 `-nodisplaysleepDC6 -noDC9 dc6config=0`（显示休眠相关试验参数），未写入 `config.plist`。如遇到显示器休眠后黑屏可尝试加入，正常时无需保留。

## 已加载驱动与对应硬件

| 硬件 | 驱动（版本） | 说明 |
|---|---|---|
| 核显 | `Lilu 1.7.2` → `AMFIAnchor 0.1.2` → `AMFIAnchorInjector 1.0.0` → `WhateverXe 0.9.0` | 系统侧另安装 `WhateverXe-Graphics 0.4.6`（`/Library/Extensions`、`/Library/GPUBundles`） |
| SMC / 电源 | `VirtualSMC 1.3.8`、`SMCProcessor 1.3.8`、`SMCBatteryManager 1.3.8`、`CPUFriend 1.3.0`、`CPUFriendDataProvider 1.0.1` | 无真实 SMC 温度/风扇读数 |
| 触控板 | `VoodooI2C 2.9.1`、`VoodooI2CHID 1`、`VoodooInput 1.1.7` | 配合 `SSDT-TPD0.aml` |
| 键盘 | `VoodooPS2Controller 2.3.7` | |
| Wi-Fi | `ForbiddenItlwm 0.8.0`、`BTLEAdvFixup 0.9.14` | 替代 AirportItlwm，提供 AWDL 相关能力（AirDrop / 接力未复测） |
| 蓝牙 | 内置 Intel AX201（USB `8087:0026`）：`IntelBluetoothFirmware 2.5.4` + `BlueToolFixup 2.7.2` + `BTLEAdvFixup 0.9.14` | 固件已加载（ioreg `FirmwareLoaded=Yes`），可正常配对；系统信息里的 `THIRD_PARTY_DONGLE` / VID `0x004C` 为 BlueToolFixup 伪装显示，**并非外接适配器** |
| 音频 | `VoodooHDA_BL 3.7.1` | 扬声器 / 耳机 / 麦克风可用 |
| USB | `USBToolBox 1.2.0` + `UTBMap 1.1` | 本机定制端口映射 |
| 其他 | `ECEnabler 1.0.6`、`RestrictEvents 1.1.6`、`NVMeFix 1.1.3`、`BlueToolFixup 2.7.2`、`IntelBluetoothFirmware 2.5.4`、`BlockRTL8152 1.0.0` | `BlockRTL8152` 屏蔽 RTL8152 USB 网卡驱动匹配 |

## ACPI（SSDT）

| 文件 | 用途 |
|---|---|
| `SSDT-EC.aml` | 仿冒 EC |
| `SSDT-PLUG.aml` | `plugin-type=1`，启用 X86PlatformPlugin |
| `SSDT-RTCAWAC.aml` | RTC / AWAC 修复 |
| `SSDT-USBX.aml` | USB 供电属性 |
| `SSDT-PNLF.aml` | 内屏亮度（`_UID=19`，`PNLF→XNLF` 限 DSDT） |
| `SSDT-XOSI.aml` | `_OSI` → `XOSI` |
| `SSDT-TPD0.aml` | 触控板 I2C/GPIO 描述 |
| `SSDT-PMC.aml` | 保留但禁用 |

> 这些表均基于本机 DSDT 生成，换到其它型号/BIOS 的机器上不保证可用。
