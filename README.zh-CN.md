# Photonicat 1（OpenWrt 6.12.28）的 WCN7850 HE160

这是一组实验性 OpenWrt 补丁，用于在 Photonicat 1 的单 PDEV Qualcomm WCN7850 上启用 5 GHz HE160。

## 实测结果

已在 Photonicat 1、Linux 6.12.28 上验证，源码基线为 [photonicat/photonicat_openwrt 提交 4d96cd108e235682e4d9574a9449abc098f42438](https://github.com/photonicat/photonicat_openwrt/tree/4d96cd108e235682e4d9574a9449abc098f42438)，ath12k/mac80211 使用该源码树对应的 backports。

- iw dev 显示信道 36、160 MHz、中心频率 5250 MHz。
- hostapd 完成 60 秒 CAC，日志为 radar_detected=0，之后 AP 启用。
- 两个已关联客户端报告 HE 160 MHz 协商速率 2882.3 和 3241.9 Mbit/s；设备所有者实际测速约 900 Mbit/s。
- 监管域配置保持为 CN。

运行日志还出现了部分组成频率的 "Can't set DFS state" 警告，但 CAC 仍完成，客户端也以 160 MHz 关联。这是特定设备和固件上的实验结果，不构成监管合规认证，也不保证其他国家、固件或信道可用。请勿通过更改监管域绕过限制。本补丁不处理 6 GHz。

## 补丁说明

以下文件来自实际构建时使用的 OpenWrt 补丁队列：

1. patches/ath12k/950-ath12k-restore-wcn7850-dfs-widths.patch：为单 PDEV WCN7850 增加包含 160 MHz 的单信道 DFS 接口组合。
2. patches/ath12k/951-ath12k-enable-wcn7850-vht160-for-he160.patch：保留固件报告的 VHT160 能力位，以满足当前 cfg80211 验证路径，同时继续禁用 80+80。
3. patches/ath12k/952-ath12k-fix-cac-running-state.patch：根据完整 chandef 检测 CAC，覆盖主信道非 DFS、子信道包含 DFS 的情况。
4. patches/subsys/342-cfg80211-he160-without-vht160.patch：当设备报告 5 GHz HE160 能力但未报告 VHT160 时，让 cfg80211 正确接受 HE160。

## 应用到匹配的 OpenWrt 源码

必须使用上方固定的 Photonicat 源码提交。安装脚本会拒绝错误的 HEAD，也不会覆盖同名但内容不同的补丁。

    git clone https://github.com/photonicat/photonicat_openwrt.git
    cd photonicat_openwrt
    git checkout 4d96cd108e235682e4d9574a9449abc098f42438

    # 在本补丁仓库根目录运行：
    ./scripts/install-patches.sh /path/to/photonicat_openwrt

补丁会放入 package/kernel/mac80211/patches/ath12k/ 和 package/kernel/mac80211/patches/subsys/。在目标配置中启用 ath12k、QMI helpers、QRTR、QRTR-MHI、MHI 和所需的加密内核模块，然后编译：

    make package/kernel/mac80211/clean
    make package/kernel/mac80211/compile V=s -j1

检查 bin/targets/rockchip/armv8/packages/ 中生成的软件包。构建时必须匹配设备正在运行的内核配置和软件包 ABI。

## 安装到路由器

优先刷写由匹配源码构建的完整固件。若只更新模块，需同时安装同一次构建生成的 kmod-cfg80211、kmod-mac80211、kmod-ath12k 及发生变化的依赖包。切勿混用不同内核版本或 ABI 的软件包。

安装前，在路由器上核对：

    uname -r
    opkg status kernel | grep '^Version:'

两项都必须与构建结果匹配。仅传输这次构建生成的软件包，使用 opkg 安装后重启。首次启动期间应保留有线管理连接。

安装后，已验证的无线配置为：

    uci set wireless.radio1.country='CN'
    uci set wireless.radio1.band='5g'
    uci set wireless.radio1.channel='36'
    uci set wireless.radio1.htmode='HE160'
    uci commit wireless
    wifi reload radio1

首次启动时需等待完整 CAC 周期再判断 AP 是否启动；本次设备监管数据对应 hostapd 60 秒。可用 iw dev 和 iw dev phy1-ap0 station dump 检查工作宽度与客户端协商情况。

## 注意事项

- 仅在 Photonicat 1 / WCN7850 / Linux 6.12.28 / 信道 36 上实测。
- 设备报告的 WCN7850 自管理监管规则和 DFS 行为依赖具体固件。
- 本仓库只发布源码补丁和说明，不包含内核模块或固件镜像；内核模块有 ABI 依赖，应在目标源码树本地构建。
- 这些改动尚未提交或被 Linux/OpenWrt 上游接受。
