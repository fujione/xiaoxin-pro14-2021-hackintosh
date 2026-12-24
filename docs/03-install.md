# 03 · 制作 U 盘并安装 macOS

> 目标：从零做出一个可引导的 OpenCore U 盘并装上 macOS Tahoe 26.7.x（本机实测 26.7.4 / `25G429`）。
> 开始前请确认已阅读 [README · 开始之前](../README.md#开始之前必读)，并已经备份好 Windows 数据。

## 准备清单

| 物品 | 要求 |
|---|---|
| U 盘 | ≥ 16GB（本机使用的是 16GB FAT32 `OC_USB`） |
| 另一台电脑 | Windows 或 Mac 均可（用于刷写 U 盘 / 下载恢复镜像） |
| 本仓库 | `git clone` 或下载 ZIP |
| macOS 恢复文件 | `com.apple.recovery.boot/BaseSystem.dmg` + `BaseSystem.chunklist`（约 1GB 容器） |
| GenSMBIOS | https://github.com/corpnewt/GenSMBIOS（生成你自己的 SMBIOS） |

## 第 1 步：生成你的 SMBIOS 并填入 config.plist

仓库里的 `EFI/OC/config.plist` 已清空 SMBIOS 敏感字段，**必须自己生成**：

1. 运行 GenSMBIOS（Windows/Mac 均可）→ 选 `3. Generate SMBIOS` → 机型输入 `MacBookPro16,2` → 生成若干组结果。
2. 取其中一组，打开 `EFI/OC/config.plist`（ProperTree / OCAT 均可），填入：

| 配置路径 | 填入的值 |
|---|---|
| `PlatformInfo → Generic → SystemProductName` | `MacBookPro16,2`（保持不变） |
| `PlatformInfo → Generic → SystemSerialNumber` | 生成的 Serial |
| `PlatformInfo → Generic → MLB` | 生成的 Board Serial |
| `PlatformInfo → Generic → SystemUUID` | 生成的 SmUUID |
| `PlatformInfo → Generic → ROM` | 任选一个**本机网卡 MAC 的 6 字节**（`Data` 类型，如 `001122334455`） |

3. 保存为 XML plist；用 `plutil -lint EFI/OC/config.plist` 检查语法。

> ⚠️ 不要直接使用别人的 Serial / MLB。每台机器都要独立一套。

## 第 2 步：制作安装 U 盘

### 方式 A（本仓库验证过的结构）：恢复镜像 + OpenCore

最终 U 盘目录应长这样（根目录下两个文件夹）：

```text
/Volumes/OC_USB
├── EFI/
│   ├── BOOT/BOOTx64.efi
│   └── OC/ ...（ACPI、Drivers、Kexts、Resources、Tools、OpenCore.efi、config.plist）
└── com.apple.recovery.boot/
    ├── BaseSystem.dmg
    └── BaseSystem.chunklist
```

步骤：

1. 把 U 盘格式化为 **FAT32**（磁盘工具：抹掉 → 格式选 `MS-DOS (FAT)`，方案 `GUID 分区图`；Windows 下可用磁盘管理建 FAT32 分区）。
2. 把本仓库的 `EFI/` 整个复制到 U 盘根目录。
3. 准备 `com.apple.recovery.boot`：
   - 若你已有能启动的 macOS 恢复 U 盘（比如本机正在用的那份），直接把它根目录的 `com.apple.recovery.boot` 整个复制过来即可；
   - 或使用 OpenCorePkg 自带的 `macrecovery.py` 从 Apple 下载最新恢复镜像（在 OpenCorePkg 的 `Utilities/macrecovery` 目录运行，`python3 macrecovery.py -h` 查看参数；下载完成后会生成 `BaseSystem.dmg` + `BaseSystem.chunklist`，放入 `com.apple.recovery.boot/` 即可）。

### 方式 B：完整安装盘（有另一台 Mac 时更省事）

1. 在另一台 Mac 上下载 `Install macOS Tahoe.app`。
2. 制作启动盘：
   ```bash
   sudo /Applications/Install\ macOS\ Tahoe.app/Contents/Resources/createinstallmedia --volume /Volumes/OC_USB
   ```
3. 再用 `diskutil mount diskXs1` 挂载 U 盘的 EFI 分区，把本仓库的 `EFI/` 拷进去（覆盖原有 EFI 即可）。

## 第 3 步：设置 BIOS

按 [02-bios.md](02-bios.md) 确认：Secure Boot 关闭、标准 NVMe、UEFI Only、Fast Boot 可关。完成后插入 U 盘，开机按 `F12` 选择 U 盘启动。

## 第 4 步：从 U 盘引导并安装

1. 出现 OpenCanopy 图形菜单（GoldenGate 主题）后，选择 **Install macOS / 恢复（BaseSystem / macOS Recovery）**。
2. 进入恢复界面后，先打开 **磁盘工具**：
   - 左侧选中内置硬盘，查看是否已有空闲空间；在空闲空间上新增 APFS 分区（名称如 `Macintosh HD`，大小按需，本机约 100GB）。
   - ⚠️ 不要抹掉整个硬盘，不要动 `Windows-SSD`、`Data` 等 Windows 分区。
3. 关闭磁盘工具，回到恢复主界面选择 **安装 macOS**，目标选刚建的 APFS 分区。
4. 安装过程会多次重启。**每次重启都要从 U 盘引导**（F12 → U 盘），然后在 OpenCanopy 菜单里选择继续安装的那一项（macOS Installer / 安装盘）。
5. 第一次进入桌面（配置向导）：
   - 可以先跳过 Apple ID 登录；
   - 进入桌面后先跑一次体检：`bash scripts/check-status.sh`（从仓库目录运行，输出确认显卡、kext、Wi-Fi 是否正常）。

## 第 5 步：安装显卡驱动包

macOS 26 需要安装系统侧的 WhateverXe 图形驱动包才能启用核显加速（仅靠 EFI 里的 WhateverXe.kext 不够）：

1. 下载上游 **WhateverXe Graphics 0.4.6**（https://github.com/b00t0x/WhateverXe Releases），得到 `WhateverXe-Graphics-0.4.6.pkg`。
2. 双击安装（需要管理员密码；安装会写入 `/Library/Extensions` 与 `/Library/GPUBundles`，并重建内核扩展缓存）。
3. 重启，确认 `kextstat | grep -Ei "WhateverXe|AMFIAnchor|AppleIntelTGL"` 有输出、Metal 支持正常。

## 第 6 步：收尾与迁移引导

按照 [04-post-install.md](04-post-install.md) 完成：声卡/蓝牙/HiDPI 检查、把 EFI 从 U 盘迁移到硬盘 ESP（保留 Windows）、设置启动顺序。

## 常见卡住的位置

| 现象 | 去哪看 |
|---|---|
| 卡 `EXITBS:START` | Booter Quirks 被改动；恢复仓库原始 config（见 [05-troubleshooting](05-troubleshooting.md)） |
| 进桌面黑屏/花屏 | 核对 `-igfxdvmt`、`framebuffer-stolenmem` 与 WhateverXe pkg（见 docs/04、05） |
| 图形菜单不显示、只有文字 | `Resources/Image/Acidanthera/GoldenGate` 缺失（重新复制完整 `EFI/`） |
| 找不到安装盘 | 恢复镜像目录名必须为 `com.apple.recovery.boot`，且与 `EFI` 同级在 U 盘根目录 |
