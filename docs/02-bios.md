# 02 · BIOS 设置要点

> 适用：小新 Pro 14 2021（Intel，`82GH`），BIOS `FJCN65WW`。
> 不同 BIOS 版本菜单名可能略有差异；**找不到的项保持默认即可**，本机未修改任何隐藏项（未刷改版 BIOS）。

## 进入 BIOS

- 关机后按 `F2` 进入 BIOS Setup，`F12` 进入启动菜单（Boot Menu）。
- 建议先在 BIOS 里 **Load Setup Defaults** 恢复一次默认，再按下面逐项确认，避免上一版设置残留。

## 必查项

| 项目 | 设置 | 原因 |
|---|---|---|
| Secure Boot | **Disabled** | OpenCore 与 AMFIAnchor 需要；双系统 Windows 也不受影响 |
| VMD / Intel RST（若存在） | **Disabled / AHCI / 标准 NVMe** | macOS 只能识别标准 NVMe；本机默认即标准 NVMe，未改 |
| CFG Lock | 无选项则保持默认 | 配置已启用 `AppleXcpmCfgLock` + `AppleXcpmExtraMsrs`，不依赖 BIOS 解锁 |
| DVMT Pre-Allocated | **固定 60MB（无需修改）** | 本机 BIOS 不暴露该选项；config 已配 `-igfxdvmt` + `framebuffer-patch-enable` + `framebuffer-stolenmem`（60MB）+ `AAPL,GfxYTile=1` |
| Boot Mode | **UEFI Only**（如有 Legacy 选项则关闭） | OpenCore 需要纯 UEFI 引导 |
| 虚拟化 VT-x / VT-d | 可保持开启 | 配置内核 Quirk 已含 `DisableIoMapper=True`；如遇异常可试关 VT-d |
| 快速启动（Fast Boot） | 建议 Disabled | 方便用 F12 选择 U 盘；也让硬件初始化更完整 |
| 安全芯片 / 指纹相关 | 保持默认 | 黑苹果不使用，不影响引导 |

> ⚠️ 该型号 BIOS **不支持 UEFI MAT（Memory Attributes Table）**，这是 Tiger Lake 小新/ThinkBook 类机型常见情况，OpenCore 配置中的 Booter Quirks 已针对它调整，**不要自行改回默认**，否则容易卡 `EXITBS:START`。

## 启动顺序

1. 首次安装：按 `F12` 手动选择 U 盘（`OC_USB`），无需改 BIOS 启动顺序。
2. 装好后迁移引导到硬盘：在 BIOS 的 Boot 列表把硬盘上的 UEFI 项（OpenCore / UEFI OS）调到第一，或继续用 `F12` 选择。
3. Boot 菜单里如果出现多个 "UEFI OS"，以能进入 OpenCore 图形菜单的那个为准。

## Windows 侧的注意事项（双系统）

- 安装前关闭 Windows **设备加密 / BitLocker**（或先导出恢复密钥）：改动引导顺序/EFI 分区可能触发恢复界面。
- 建议关闭 Windows **快速启动（Fast Startup）**：避免 NTFS 分区一直处于休眠占用状态，以及双系统时钟错乱。
- **绝对不要**删除或覆盖 EFI 分区里的 `EFI/Microsoft`；迁移 OpenCore 前先用 `scripts/backup-efi.sh` 做整分区备份。
- 在 Windows 下升级过 BIOS 或重置过 BIOS 后，记得重新确认 Secure Boot 已关闭。
