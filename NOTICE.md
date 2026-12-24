# NOTICE · 第三方组件与许可

本仓库 `EFI/` 目录中分发的 kext、EFI 二进制与主题文件均为未修改的上游发行版本，仅用于让同型号用户可以一键复现。
**它们的版权与许可归各上游作者所有**，与本仓库的 MIT 许可无关。如你是作者不希望被再分发，请提交 Issue，我们会立即移除或改为脚本拉取。

> 版本来自各 kext 的 `Info.plist`（2026-12-24 核对）。

## EFI / OpenCore

| 组件 | 版本 | 来源 |
|---|---|---|
| OpenCore / BOOTx64 / OpenRuntime / OpenCanopy / OpenShell | 1.0.8 (RELEASE, 2026-09-28) | https://github.com/acidanthera/OpenCorePkg |
| HfsPlus.efi | — | https://github.com/acidanthera/OcBinaryData |
| ResetNvramEntry.efi | 随 OpenCore | https://github.com/acidanthera/OpenCorePkg |
| OpenCanopy 主题 `GoldenGate` | 随 OpenCore 资源 | https://github.com/acidanthera/OpenCorePkg |

## Kexts

| Kext | 版本 | Bundle ID | 来源 / 说明 |
|---|---|---|---|
| Lilu | 1.7.2 | `as.vit9696.Lilu` | https://github.com/acidanthera/Lilu |
| VirtualSMC | 1.3.8 | `as.vit9696.VirtualSMC` | https://github.com/acidanthera/VirtualSMC |
| SMCProcessor | 1.3.8 | `as.vit9696.SMCProcessor` | 同上 |
| SMCBatteryManager | 1.3.8 | `ru.usrsse2.SMCBatteryManager` | 同上 |
| WhateverXe | 0.9.0 | `org.b00t0x.WhateverXe` | https://github.com/b00t0x/WhateverXe（BSD-3-Clause，见上游 LICENSE.txt） |
| AMFIAnchor | 0.1.2 | `org.b00t0x.AMFIAnchor` | 同上（WhateverXe 仓库） |
| AMFIAnchorInjector | 1.0.0 | `org.b00t0x.AMFIAnchorInjector` | 同上 |
| RestrictEvents | 1.1.6 | `as.vit9696.RestrictEvents` | https://github.com/acidanthera/RestrictEvents |
| NVMeFix | 1.1.3 | `org.acidanthera.NVMeFix` | https://github.com/acidanthera/NVMeFix |
| CPUFriend | 1.3.0 | `org.acidanthera.driver.CPUFriend` | https://github.com/acidanthera/CPUFriend |
| CPUFriendDataProvider | 1.0.1 | `org.acidanthera.driver.CPUFriendDataProvider` | 本机定制电源数据（由 CPUFriend 生成，建议保留或自行重新生成） |
| ECEnabler | 1.0.6 | `com.1Revenger1.ECEnabler` | https://github.com/1Revenger1/ECEnabler |
| VoodooPS2Controller | 2.3.7 | `as.acidanthera.voodoo.driver.PS2Controller` | https://github.com/acidanthera/VoodooPS2 |
| VoodooI2C（含 VoodooGPIO / VoodooI2CServices / VoodooInput） | 2.9.1 | `com.alexandred.VoodooI2C` | https://github.com/VoodooI2C/VoodooI2C（Dortania CI 构建，含 Tiger Lake LP GPIO `INT34C5` 支持；VoodooInput 1.1.7） |
| VoodooI2CHID | 1 | `com.alexandred.VoodooI2CHID` | 同上 |
| USBToolBox | 1.2.0 | `com.dhinakg.USBToolBox.kext` | https://github.com/USBToolBox/kext |
| UTBMap | 1.1 | `com.dhinakg.USBToolBox.map` | 本机 USB 端口定制（TXHC 2 口 + XHCI 6 口，含摄像头与蓝牙内置口） |
| IntelBluetoothFirmware | 2.5.4 | `com.zxystd.IntelBluetoothFirmware` | https://github.com/OpenIntelWireless/IntelBluetoothFirmware |
| BlueToolFixup | 2.7.2 | `as.acidanthera.BlueToolFixup` | https://github.com/acidanthera/BrcmPatchRAM |
| ForbiddenItlwm | 0.8.0 | `com.retropineaple.ForbiddenItlwm` | https://github.com/retropineaple/ForbiddenItlwm（GPL-2.0，AirDrop/AWDL for Intel Wi-Fi） |
| BTLEAdvFixup | 0.9.14 | `com.retropineaple.BTLEAdvFixup` | 同上 |
| VoodooHDA_BL | 3.7.1 | `org.voodoo.driver.VoodooHDA` | VoodooHDA 的 macOS 26 (Tahoe) 适配改版（原项目：VoodooHDA；具体改版仓库待补充） |
| BlockRTL8152 | 1.0.0 | `com.local.BlockRTL8152` | 屏蔽 Realtek RTL8152 USB 网卡（`0bda:8152`）的驱动匹配，避免干扰；如使用该网卡上网请在 config 中禁用 |

> `IntelBTPatcher` 与 `BTLEAdvFixup` 会 hook 同一函数，**二者互斥**（同时加载会导致 Lilu panic），因此本配置中 `IntelBTPatcher` 保持禁用。

## 系统侧驱动包（不随仓库分发）

| 组件 | 版本 | 来源 / 说明 |
|---|---|---|
| WhateverXe-Graphics | 0.4.6 | https://github.com/b00t0x/WhateverXe Releases。安装后落到 `/Library/Extensions`（`AppleIntelTGLCompat.kext`、`AppleIntelTGLGraphics.kext`、`AppleIntelTGLGraphicsFramebuffer.kext`）与 `/Library/GPUBundles`。 |

## ACPI（SSDT）

| 文件 | 说明 |
|---|---|
| `SSDT-EC.aml` | 仿冒 EC（Embedded Controller） |
| `SSDT-PLUG.aml` | 注入 `plugin-type=1`，加载 X86PlatformPlugin |
| `SSDT-RTCAWAC.aml` | 修复 RTC 唤醒（AWAC） |
| `SSDT-USBX.aml` | USB 供电属性 |
| `SSDT-PNLF.aml` | 内屏背光控制（`_UID=19`，`PNLF→XNLF` 限 DSDT） |
| `SSDT-XOSI.aml` | 将 `_OSI` 映射为 `XOSI`（Windows 10 判定） |
| `SSDT-TPD0.aml` | 触控板 `TPD0` 的 I2C/GPIO 描述（`INT34C5`） |
| `SSDT-PMC.aml` | 保留但禁用（本机不使用） |

以上 SSDT 均基于本机 DSDT 反编译生成，**仅适配本机型号与 BIOS 版本**。

## extras

| 文件 | 说明 |
|---|---|
| `hidpi-override-mi-monitor/DisplayVendorID-61a9/DisplayProductID-27a1` | 小米 4K 外接显示器的 HiDPI `scale-resolutions` 覆盖文件（可选） |

## 许可范围说明

本仓库 `LICENSE`（MIT）仅覆盖仓库内原创的**文档、脚本与配置文件**；`EFI/` 下打包或在本文档中引用的第三方 kext、EFI 二进制、主题资源与安装包，其版权与许可仍归各自上游作者所有（详见上表及各行说明）。
