#!/bin/bash
# 备份本机内置硬盘的 EFI 分区到桌面（只读复制，不会修改原分区）
# 用法：sudo bash scripts/backup-efi.sh

set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  echo "需要管理员权限，请这样运行："
  echo "  sudo bash $0"
  exit 1
fi

# 定位内置物理磁盘上的 EFI 分区（形如 disk0s1）
EFI_DEV=$(diskutil list | awk '
  /^\/dev\/disk[0-9]+ \(internal, physical\)/ { internal=1; next }
  /^\/dev\/disk/ { internal=0 }
  internal && / EFI / { print $NF; exit }
')

if [ -z "${EFI_DEV:-}" ]; then
  echo "未找到内置硬盘的 EFI 分区，请先运行 diskutil list 检查。"
  exit 1
fi
echo "EFI 分区：$EFI_DEV"

diskutil mount "$EFI_DEV" >/dev/null 2>&1 || diskutil mount readOnly "$EFI_DEV" >/dev/null
MOUNT_POINT=$(diskutil info "$EFI_DEV" | awk -F': *' '/Mount Point/{print $2}')
if [ -z "${MOUNT_POINT:-}" ] || [ ! -d "$MOUNT_POINT/EFI" ]; then
  echo "挂载失败或 $MOUNT_POINT/EFI 不存在。"
  exit 1
fi
echo "已挂载：$MOUNT_POINT"

USER_HOME=$(eval echo "~${SUDO_USER:-$USER}")
DEST="$USER_HOME/Desktop/EFI-backup-$(date +%Y%m%d-%H%M%S)"
cp -R "$MOUNT_POINT" "$DEST"
chown -R "${SUDO_USER:-$USER}:staff" "$DEST" 2>/dev/null || true

echo "备份完成：$DEST"
echo "目录内容："
ls -la "$DEST/EFI" 2>/dev/null || true
echo "请妥善保存该备份；迁移或更新 EFI 前务必再次确认其中包含 EFI/Microsoft。"
