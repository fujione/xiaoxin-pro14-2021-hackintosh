# 04 · 装好之后的收尾（Post-install）

> 进入桌面并跑过 `scripts/check-status.sh` 之后，按本文逐项确认。每改一次配置，**先备份 `config.plist`**，并保留 U 盘上的可用 EFI 作为回退。

## 1. 显卡：WhateverXe 图形驱动包

- 安装上游 `WhateverXe-Graphics-0.4.6.pkg`（见 [03-install.md 第 5 步](03-install.md)）。
- 它会把 `AppleIntelTGLCompat.kext`、`AppleIntelTGLGraphics.kext`、`AppleIntelTGLGraphicsFramebuffer.kext` 安装到 `/Library/Extensions`，驱动 bundle 安装到 `/Library/GPUBundles`。
- 验证：
  ```bash
  kextstat | grep -Ei "WhateverXe|AMFIAnchor|AppleIntelTGL"
  system_profiler SPDisplaysDataType | grep -Ei "Chipset|Metal|Resolution"
  ```
- 注意事项：
  - `csr-active-config` 必须保持 `03080000`；
  - `boot-args` 必须保留 `-allow3d -disablegfxfirmware`（本机还使用 `-igfxdvmt` 与 `-wex-tgl-edp-keep`）；
  - **不要**同时启用 `WhateverGreen.kext`；
  - 不要同时安装 OCLP 的显卡/Wi-Fi root 补丁。

## 2. Wi-Fi：ForbiddenItlwm

已随 EFI 配置完成，无需额外安装：

- kext：`ForbiddenItlwm.kext 0.8.0` + `BTLEAdvFixup.kext 0.9.14`（GPL-2.0）
- boot-args：`-btleadv -itlawdlanybuild`
- 启用的 `AirportItlwm.kext`、`itlwm.kext` 条目保持禁用（且对应文件未随仓库提供）。

> ⚠️ 升级 macOS 之前，先临时移除 `-btleadv`（及其它 AWDL 相关参数）再更新，否则增量更新可能失败；这是 ForbiddenItlwm 上游的明确要求。

## 3. 蓝牙

- **当前方案（已实测可用）**：使用**内置 Intel AX201 蓝牙**（内部 USB 枚举 `8087:0026`），不需要外接 USB 适配器。
- 所需 kext（EFI 中均已启用）：`IntelBluetoothFirmware 2.5.4`、`BlueToolFixup 2.7.2`、`BTLEAdvFixup 0.9.14`；`IntelBTPatcher` 保持禁用且文件未附。
  - 原因：`BTLEAdvFixup` 与 `IntelBTPatcher` 会 hook 同一个函数，同时加载会导致 Lilu panic，`IntelBTPatcher` 的职责由 `BTLEAdvFixup` 接管。
- 验证方式：
  - `ioreg -p IOUSB -l -w0 | grep -A25 "Bluetooth USB Host Controller" | grep -E "idVendor|idProduct|FirmwareLoaded"`：应看到 `idVendor = 32903`（`0x8087`）、`idProduct = 38`（`0x0026`）、`"FirmwareLoaded" = Yes`。
  - `kextstat | grep -Ei "IntelBluetoothFirmware|BlueToolFixup|BTLEAdvFixup"`：三个 kext 均已加载。
- 说明：系统信息 / 系统设置里显示 `Chipset: THIRD_PARTY_DONGLE`、`Transport: USB`、`Vendor ID: 0x004C (Apple)` 是 `BlueToolFixup` 伪装后的显示结果，**不代表外接 USB 蓝牙**；AX201 的蓝牙部分本身就挂在内部 USB 总线上，`Transport: USB` 是正常的。

## 4. 声卡

- `VoodooHDA_BL.kext 3.7.1` 已在 EFI 中启用，ALC287 的扬声器、耳机孔、麦克风可用。
- 若系统设置 → 声音里没有输出设备：确认 `kextstat | grep -i voodoohda`，然后重启或重新安装 EFI。
- 内置 Intel SST 数字麦不由 macOS 原生支持；当前麦克风走 VoodooHDA 的模拟输入。

## 5. 外接显示器与 HiDPI

- 外接 Type-C / DisplayPort 显示器可直接输出；本机实测一台小米 4K 显示器（`DisplayVendorID 0x61a9` / `DisplayProductID 0x27a1`）在 4096×2304 @100Hz 下工作正常。
- 如你的显示器型号恰好相同，可安装仓库附带的 HiDPI 覆盖文件：

  ```bash
  sudo mkdir -p /Library/Displays/Contents/Resources/Overrides/DisplayVendorID-61a9
  sudo cp extras/hidpi-override-mi-monitor/DisplayVendorID-61a9/DisplayProductID-27a1 \
          /Library/Displays/Contents/Resources/Overrides/DisplayVendorID-61a9/
  ```

  注销或重启后，在 系统设置 → 显示器 中选择 HiDPI 缩放分辨率。该文件仅适用于这一款显示器；其他显示器可用 BetterDisplay 等工具生成，或不做 HiDPI。
- 内屏：`SSDT-PNLF` 提供亮度调节；若亮度滑块失效或内屏黑屏，见 [05-troubleshooting](05-troubleshooting.md)。

## 6. 把 EFI 迁移到硬盘 ESP（脱离 U 盘）

> ⚠️ 先备份！本机 ESP 里同时有 Windows 的 `EFI/Microsoft`，覆盖了就进不了 Windows。

1. **备份整个 EFI 分区**：
   ```bash
   bash scripts/backup-efi.sh
   ```
   脚本会用 `diskutil` 挂载内置磁盘的 EFI 分区，并把整个 `/Volumes/EFI` 复制到 `~/Desktop/EFI-backup-<时间>`；同时请把 U 盘上的 EFI 再留一份。
2. **检查目标分区**：`diskutil list` 确认内置硬盘的 EFI 分区（本机 `disk0s1`，约 272MB）足够放 `EFI`（约 36MB）。如果不够，清理无关文件或继续用 U 盘引导。
3. **复制**：把 U 盘上的 `EFI/OC` 复制到内置 ESP 的 `EFI/` 下；把 `EFI/BOOT/BOOTx64.efi` 复制到 ESP 的 `EFI/BOOT/`（如该目录已有 Windows 的 `bootmgr.efi` 等文件，**不要删除**，只补入 `BOOTx64.efi`）。
   - 确认最终结构：
     ```text
     /Volumes/EFI/EFI/
     ├── BOOT/BOOTx64.efi
     ├── Microsoft/        ← 保持原样，不要动
     └── OC/...
     ```
4. **设置启动顺序**：重启，F2 进 BIOS，在 Boot 顺序里把硬盘上的 OpenCore / UEFI OS 调到第一（看不到就先 F12 手动选硬盘进一次系统）。也可以先拔掉 U 盘，用 F12 → 硬盘验证能进 OpenCore 菜单再设顺序。
5. **拔掉 U 盘重启验证**：macOS 与 Windows 都能正常启动。
6. 之后更新 EFI 时，记得同时更新 U 盘备份和硬盘 ESP 两份。

## 7. 睡眠

- 本机的睡眠/唤醒尚未完整验证。在调通之前，请避免合盖装包长期放置；可先在 系统设置 → 电池/锁定 中把自动睡眠时间调长或使用屏幕休眠。
- 试睡后若出现无法唤醒、花屏或重启，请恢复 U 盘 EFI 并在 Issue 里附上 `scripts/check-status.sh` 输出与复现步骤。

## 8. 日常维护清单

- 系统更新前：备份 EFI + 移除 `-btleadv` 相关参数；更新后如核显/Wi-Fi 失效，先确认 WhateverXe 与 ForbiddenItlwm 是否发布了匹配新版本的构建。
- 不要随意清空 NVRAM（OpenCore 菜单里的 ResetNvram 项）；清空后 SMBIOS/启动参数会短暂回到默认值，重启后会由 config 重新写入，但若 config 内 SMBIOS 是空的就会丢序列号。
- 每次改动 config 后跑一次 `scripts/check-status.sh` 记录基线。
