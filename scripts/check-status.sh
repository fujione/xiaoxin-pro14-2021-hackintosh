#!/bin/bash
# 联想小新 Pro 14 2021 黑苹果 · 一键体检脚本
# 用法：bash scripts/check-status.sh    （输出会同时打印到屏幕；可重定向到 status.txt 提 Issue）
# 说明：不采集序列号、Apple ID、Wi-Fi 名称等隐私信息；MAC 地址在输出中已打码。

set -u
sep() { printf '\n===== %s =====\n' "$1"; }
mask_mac() { sed -E 's/([0-9A-Fa-f]{2}(:[0-9A-Fa-f]{2}){5})/xx:xx:xx:xx:xx:xx/g; s/([0-9A-Fa-f]{2}(-[0-9A-Fa-f]{2}){5})/xx-xx-xx-xx-xx-xx/g'; }

sep "0. 生成时间"
date "+%Y-%m-%d %H:%M:%S %z"

sep "1. 系统版本"
sw_vers
uname -r

sep "2. 机型 / 处理器 / 内存"
system_profiler SPHardwareDataType 2>/dev/null | grep -E "Model Name|Model Identifier|Chip|Processor Name|Processor Speed|Total Number of Cores|Memory" || true
sysctl -n machdep.cpu.brand_string 2>/dev/null || true
echo "physicalcpu=$(sysctl -n hw.physicalcpu 2>/dev/null) logicalcpu=$(sysctl -n hw.logicalcpu 2>/dev/null)"

sep "3. 电源与热节流状态"
pmset -g therm 2>/dev/null | tail -6 || true
echo "xcpm.mode=$(sysctl -n machdep.xcpm.mode 2>/dev/null || echo n/a)"

sep "4. CPU 负载（iostat 两次采样）"
iostat -c 2 -w 1 2>/dev/null | tail -2 || true
uptime

sep "5. 当前 CPU 占用 Top 10"
ps -Ao pcpu,pmem,pid,comm -r 2>/dev/null | head -n 11 || echo "ps 不可用"

sep "6. 内存压力"
memory_pressure 2>/dev/null | tail -n 2 || true
sysctl -n vm.swapusage 2>/dev/null || true

sep "7. 启动参数 / SIP"
nvram boot-args 2>/dev/null || echo "读取 boot-args 失败"
echo "csr-active-config: $(nvram -p 2>/dev/null | awk '$1=="csr-active-config"{print $2}')"

sep "8. 显卡 / 显示"
system_profiler SPDisplaysDataType 2>/dev/null | grep -E "Chipset Model|Metal Support|Resolution|UI Looks like|Connection Type|Online|Main Display" || true

sep "9. 关键 kext 加载状态"
kextstat 2>/dev/null | grep -Ei "WhateverXe|AMFIAnchor|Lilu|VirtualSMC|SMCProcessor|SMCBatteryManager|Voodoo|ForbiddenItlwm|BTLEAdvFixup|IntelBluetoothFirmware|BlueToolFixup|USBToolBox|ECEnabler|CPUFriend|NVMeFix|RestrictEvents|AppleIntelTGL|BlockRTL8152" || echo "未匹配到任何关键 kext"

echo
echo "--- 关键模块检查 ---"
check_kext() {
  if kextstat 2>/dev/null | grep -q "$1"; then echo "[ok]   $2"; else echo "[MISS] $2"; fi
}
check_kext "as.vit9696.Lilu"                "Lilu"
check_kext "as.vit9696.VirtualSMC"          "VirtualSMC"
check_kext "org.b00t0x.WhateverXe"          "WhateverXe"
check_kext "org.b00t0x.AMFIAnchor"          "AMFIAnchor"
check_kext "com.apple.driver.AppleIntelTGLGraphics" "AppleIntelTGLGraphics (系统侧 pkg)"
check_kext "com.alexandred.VoodooI2C"       "VoodooI2C"
check_kext "com.alexandred.VoodooI2CHID"    "VoodooI2CHID"
check_kext "com.retropineaple.ForbiddenItlwm" "ForbiddenItlwm (Wi-Fi)"
check_kext "org.voodoo.driver.VoodooHDA"    "VoodooHDA (音频)"
check_kext "com.dhinakg.USBToolBox"         "USBToolBox"

sep "10. 无线 / 蓝牙 / 音频 摘要"
networksetup -listallhardwareports 2>/dev/null | grep -A2 -E "Hardware Port: (Wi-Fi|Bluetooth)" | mask_mac || true
system_profiler SPBluetoothDataType 2>/dev/null | grep -E "Bluetooth Controller|Address|Chipset|Transport|State|Firmware" | head -8 | mask_mac || true
echo "（注：Chipset 显示 THIRD_PARTY_DONGLE / VID 0x004C 是 BlueToolFixup 的伪装显示，不代表外接蓝牙；真实来源见下方 USB 节点 8087:0026）"
# 蓝牙真实来源：内置 AX201 = USB 8087:0026；系统显示的 THIRD_PARTY_DONGLE / 0x004C 是 BlueToolFixup 伪装，不代表外接适配器
echo "--- 蓝牙 USB 节点（应为 8087:0026, FirmwareLoaded=Yes）---"
ioreg -p IOUSB -l -w0 2>/dev/null | awk '/Bluetooth USB Host Controller/{f=1} f{print; if(++n>=40) exit}' | grep -E '"(idVendor|idProduct|FirmwareLoaded|locationID)"' | head -4 || true
echo "--- 蓝牙相关 kext ---"
kextstat 2>/dev/null | grep -Eio "IntelBluetoothFirmware|BlueToolFixup|BTLEAdvFixup|IntelBTPatcher" | sort -u || echo "未检测到蓝牙 kext"
system_profiler SPAudioDataType 2>/dev/null | grep -E "Default Output|Default Input|Output Source|Manufacturer" | head -8 || true

sep "完成"
echo "请将以上输出保存（例如：bash scripts/check-status.sh > status.txt）并附到 Issue。"
