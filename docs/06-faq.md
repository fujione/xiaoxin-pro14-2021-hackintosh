# 06 · 常见问题（FAQ）

**Q：为什么仓库里的 `config.plist` 序列号是空的？能用吗？**
A：为了开源安全，SMBIOS 的 `Serial / MLB / UUID / ROM` 已清空。请用 GenSMBIOS 生成属于你自己的 `MacBookPro16,2` 信息填入（见 README 与 docs/03）。空序列号通常也能开机，但 App Store / iMessage / 某些服务会异常，且不属于合规用法。

**Q：我是别的小新/ThinkBook，同样 i5-1135G7，能直接用吗？**
A：不能直接套用。`SSDT-EC/USBX/PLUG/TPD0` 与 `UTBMap.kext` 是按下本机 DSDT 与 USB 口生成的；其它机型即使 CPU 相同，ACPI 路径、I2C 触控板、USB 端口都不同，需要重新提取 DSDT 并定制。可以参考本仓库的思路和参数，但不要照抄二进制。

**Q：为什么是 MacBookPro16,2？可以换成别的机型吗？**
A：这是 10 代移动平台且接近 Tiger Lake 驱动要求的机型，本机实测可用。换机型会改变电源管理与模块加载，不建议随意改。

**Q：为什么显卡用 WhateverXe，而不是 WhateverGreen / OCLP？**
A：Tiger Lake (Xe-LP) 不在 Apple 原生驱动支持列表里，WhateverGreen 不覆盖该代核显；WhateverXe 是社区针对 Xe-LP 的适配方案（并在 macOS 26 上通过 `WhateverXe-Graphics` 安装包提供系统侧驱动）。它与 OCLP 的显卡 root 补丁不是一回事，**不要混装**，也不要同时加载 WhateverGreen。

**Q：一定要装 `WhateverXe-Graphics-0.4.6.pkg` 吗？**
A：需要。仅 EFI 里的 `WhateverXe.kext` 不够，系统侧驱动（`AppleIntelTGLCompat` / `AppleIntelTGLGraphics` / Framebuffer / MTL driver）由该 pkg 安装到 `/Library`，所以也要求 `csr-active-config=03080000` 与 `-allow3d -disablegfxfirmware`。

**Q：为什么开机会出现图形选择菜单？喜欢纯文本可以吗？**
A：这是 OpenCanopy（`GoldenGate` 主题，配置在 `Misc → Boot` 与 `Resources/`）。改成纯文本：`Misc → Boot → PickerMode = Builtin` 并去掉 `UEFI → Drivers` 里的 `OpenCanopy.efi` 即可。

**Q：`boot-args` 里的 `keepsyms=1 debug=0x100` 是什么？能删吗？**
A：用于保留内核符号与 panic 诊断信息，方便排错；对日常性能影响很小。追求干净可以删掉，但排查问题时建议留着。若加了 `-v` 会显示啰嗦启动日志，本配置默认没有 `-v`。

**Q：可以升级到下一个 macOS 版本吗？**
A：谨慎。WhateverXe 与 macOS 版本强绑定，ForbiddenItlwm/BTLEAdvFixup 也需要对应构建。升级前：备份 EFI、移除 `-btleadv` 相关参数；升级后若显卡/Wi-Fi 失效，通常要等上游适配或回退系统。本仓库仅验证 26.7.4（`25G429`）。

**Q：内置 AX201 蓝牙能用吗？需要外接 USB 适配器吗？**
A：能用，不需要外接适配器。蓝牙走内置 AX201（内部 USB `8087:0026`），由 `IntelBluetoothFirmware 2.5.4` + `BlueToolFixup 2.7.2` + `BTLEAdvFixup 0.9.14` 驱动，固件已加载（`FirmwareLoaded=Yes`），键盘已验证可连接，AirPods / 小米耳机在已配对列表中。系统信息显示的 `THIRD_PARTY_DONGLE` / `Vendor ID 0x004C` 是 BlueToolFixup 的伪装显示，不是外接设备。注意 `IntelBTPatcher` 必须保持禁用（与 `BTLEAdvFixup` 互斥，同时启用会 Lilu panic）。

**Q：指纹、摄像头、读卡器、雷电协议功能能用吗？**
A：指纹不支持；内置摄像头、读卡器、雷电设备未在本机完整验证。Type-C 外接 DP 显示器已实测可用。

**Q：为什么 `pmset -g therm` 一直显示没有热警告？是不是不热？**
A：不是。黑苹果的 VirtualSMC 没有真实 SMC 温度传感器，macOS 拿不到温度，因此**不会**触发系统级热节流，也不会调节风扇。风扇由 EC 固件直接控制。所以不能靠 `pmset` 判断温度，请以手感/实际风扇为准，必要时用 `sudo powermetrics` 或第三方监控（能否读到温度取决于驱动支持）。

**Q：能开 `-v` 或调试日志吗？**
A：可以临时加 `-v` 到 boot-args 看卡在哪一步。使用完记得去掉；`debug=0x100` 可保留。

**Q：我自己生成了 SMBIOS 后，怎么避免误提交到 Issue？**
A：贴 `config.plist` 前把 `PlatformInfo → Generic` 里的 `SystemSerialNumber`、`MLB`、`SystemUUID`、`ROM` 清空，或者只贴 `scripts/check-status.sh` 的输出（脚本不输出这些字段）。

**Q：仓库里为什么有一个 `BlockRTL8152.kext`？**
A：它屏蔽 Realtek RTL8152 USB 网卡（`0bda:8152`）的驱动匹配，避免其干扰网络/睡眠表现。如果你正使用 RTL8152 芯片的 USB 网卡上网，可在 `config.plist` 的 `Kernel → Add` 中把对应条目设为 `Enabled = False`。
