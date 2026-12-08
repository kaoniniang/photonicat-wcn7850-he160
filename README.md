# WCN7850 HE160 on Photonicat 1 (OpenWrt 6.12.28)

Experimental OpenWrt patch set enabling 5 GHz HE160 on the single-PDEV Qualcomm WCN7850 in Photonicat 1.

## Verified result

Tested on a Photonicat 1 running Linux 6.12.28, built from [photonicat/photonicat_openwrt commit 4d96cd108e235682e4d9574a9449abc098f42438](https://github.com/photonicat/photonicat_openwrt/tree/4d96cd108e235682e4d9574a9449abc098f42438), with the ath12k/mac80211 backports used by that tree.

- iw dev reported channel 36, 160 MHz, center frequency 5250 MHz.
- hostapd completed a 60-second CAC with radar_detected=0 and enabled the AP.
- Two associated clients reported HE rates of 2882.3 and 3241.9 Mbit/s at 160 MHz. The device owner also measured about 900 Mbit/s application throughput.
- The configured regulatory country remained CN.

The runtime log also contained "Can't set DFS state" warnings for some component frequencies, although CAC completed and clients associated at 160 MHz. Treat this as an experimental device-specific result, not a regulatory certification or a guarantee for other countries, firmware, or channels. Do not change the regulatory country to bypass restrictions. 6 GHz is outside this patch set.

## Patch set

The patch files are copied from the patch queue used to build the tested firmware:

1. patches/ath12k/950-ath12k-restore-wcn7850-dfs-widths.patch advertises a single-channel DFS interface combination that includes 160 MHz for single-PDEV WCN7850.
2. patches/ath12k/951-ath12k-enable-wcn7850-vht160-for-he160.patch retains the firmware-reported VHT160 bit needed by this cfg80211 validation path while keeping 80+80 disabled.
3. patches/ath12k/952-ath12k-fix-cac-running-state.patch detects CAC using the full channel definition, including DFS subchannels when the primary channel is non-DFS.
4. patches/subsys/342-cfg80211-he160-without-vht160.patch lets cfg80211 accept 5 GHz HE160 capability when VHT160 is not advertised.

## Apply to the matching OpenWrt tree

Use the Photonicat source at the exact base commit above. The helper refuses a different HEAD and refuses to overwrite a different patch with the same filename.

    git clone https://github.com/photonicat/photonicat_openwrt.git
    cd photonicat_openwrt
    git checkout 4d96cd108e235682e4d9574a9449abc098f42438

    # From this repository's root:
    ./scripts/install-patches.sh /path/to/photonicat_openwrt

The patches are placed in the OpenWrt patch queue under package/kernel/mac80211/patches/ath12k/ and package/kernel/mac80211/patches/subsys/. Enable the ath12k, QMI helpers, QRTR, QRTR-MHI, MHI, and required crypto kernel modules in the target configuration, then build:

    make package/kernel/mac80211/clean
    make package/kernel/mac80211/compile V=s -j1

Review the produced packages under bin/targets/rockchip/armv8/packages/. Build against the running device's exact kernel configuration and package ABI.

## Install on the router

Prefer a complete firmware image built from the matching source tree. For a module-only upgrade, install the matching kmod-cfg80211, kmod-mac80211, kmod-ath12k, and any changed dependency packages together. Never mix packages from a different kernel version or ABI.

Before installation, verify on the router:

    uname -r
    opkg status kernel | grep '^Version:'

Both must match the build. Transfer only the packages from that build, install them with opkg, and reboot. Keep wired access available during the first boot.

After installing, the tested radio configuration was:

    uci set wireless.radio1.country='CN'
    uci set wireless.radio1.band='5g'
    uci set wireless.radio1.channel='36'
    uci set wireless.radio1.htmode='HE160'
    uci commit wireless
    wifi reload radio1

Allow the full CAC interval before judging AP startup. On the tested regulatory data, hostapd used 60 seconds. Confirm the operating width and client negotiation with iw dev and iw dev phy1-ap0 station dump.

## Caveats

- Tested only on Photonicat 1 / WCN7850 / Linux 6.12.28 at channel 36.
- The device-reported WCN7850 self-managed regulatory rules and DFS behavior remain firmware-specific.
- This repository contains source patches and instructions, not kernel modules or firmware images. Kernel modules are ABI-specific and should be built locally.
- The changes have not been submitted to or accepted by upstream Linux/OpenWrt.
