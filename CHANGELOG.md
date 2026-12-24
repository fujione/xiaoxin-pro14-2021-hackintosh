# Changelog

## v1.0.2 · 2026-12-24

- `scripts/check-status.sh`：Wi-Fi / 蓝牙摘要中的 MAC 地址统一打码（`xx:xx:xx:xx:xx:xx`），方便直接把输出贴到 Issue
- 文案校准：`EFI/` 结构树注明需填自己的 SMBIOS 后使用；Wi-Fi 行改为「AWDL 相关能力（AirDrop / 接力未复测）」；FAQ 机型描述改为「实测可用」；修正 docs/04 错别字
- 复核项：EFI 引用文件全部存在、配置/kext 版本与文档一致、git 历史无序列号/MAC/路径残留、相对链接全部有效

## v1.0.1 · 2026-12-24

- **修正蓝牙说明**：实际使用的是**内置 Intel AX201 蓝牙**（内部 USB 枚举 `8087:0026`，`FirmwareLoaded=Yes`），由 `IntelBluetoothFirmware 2.5.4` + `BlueToolFixup 2.7.2` + `BTLEAdvFixup 0.9.14` 驱动，无需外接适配器；此前文档把系统信息里 `THIRD_PARTY_DONGLE` / VID `0x004C` 误判为外接 USB 蓝牙（那是 `BlueToolFixup` 的伪装显示）
- `scripts/check-status.sh`：新增「蓝牙 USB 节点（`8087:0026` / `FirmwareLoaded`）」与蓝牙 kext 输出
- 同步更正 README、docs/01-hardware、docs/04-post-install、docs/05-troubleshooting、docs/06-faq

## v1.0.0 · 2026-12-24

首个公开版本，整理自实机运行环境：

- macOS Tahoe 26.7.4（`25G429`），OpenCore 1.0.8（RELEASE），SMBIOS `MacBookPro16,2`
- 硬件：联想小新 Pro 14 2021（Intel，`82GH`）/ i5-1135G7 / Iris Xe 80EU / 16GB / SK Hynix BC711
- EFI：完整 OpenCore 目录（ACPI、Drivers、Kexts、Resources、Tools、config.plist）
- **脱敏**：`PlatformInfo → Generic` 中的 `SystemSerialNumber / MLB / SystemUUID / ROM` 已清空，使用前需自行生成
- 文档：硬件规格、BIOS 设置、U 盘安装、Post-install、故障排查（含发热 / `MTLCompilerService` 专题）、FAQ
- 脚本：`scripts/check-status.sh`（一键体检）、`scripts/backup-efi.sh`（备份 EFI 分区）
- extras：小米 4K 显示器 HiDPI 覆盖文件（可选）
- 元数据：MIT License、第三方组件来源与许可（NOTICE.md）、Issue 模板
