# Changelog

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
