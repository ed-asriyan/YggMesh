# shellcheck shell=sh disable=SC3043,SC2034
# YggMesh — the Internet uplinks of the node, sourced by the YggMesh scripts.
#
# wan: the WAN Ethernet port. wwan: a USB modem in ECM, NCM or RNDIS mode, or
# a phone sharing its connection over USB (USB tethering). Both are DHCP
# clients in the wan firewall zone; WAN is preferred while both work (route
# metrics, see yggmesh-apply). A USB uplink is known by its driver, not its
# name: usbnet names it usbN, ethN or wwanN depending on the device.

# Drivers of the USB uplinks: cdc_ether (CDC-ECM: Quectel modems in ECM mode,
# Huawei HiLink, ...), cdc_ncm (CDC-NCM: recent Android phones, modems),
# rndis_host (RNDIS: Android phones), ipheth (iPhones)
USB_UPLINK_DRIVERS="cdc_ether cdc_ncm rndis_host ipheth"
# The wwan device until a USB uplink was ever seen
WWAN_DEFAULT_DEV="usb0"

# Returns 0 if network device $1 is a USB uplink
is_usb_uplink() {
    local drv
    drv=$(readlink "/sys/class/net/$1/device/driver" 2>/dev/null)
    drv="${drv##*/}"
    [ -n "$drv" ] || return 1
    case " $USB_UPLINK_DRIVERS " in
        *" $drv "*) return 0 ;;
    esac
    return 1
}

# Prints the first USB uplink present, returns 1 if there is none
usb_uplink_dev() {
    local d
    for d in /sys/class/net/*; do
        d="${d##*/}"
        is_usb_uplink "$d" && { echo "$d"; return 0; }
    done
    return 1
}

# Returns 0 if netifd reports an uplink (wan or wwan) as up
uplink_is_up() {
    local i
    for i in wan wwan; do
        [ "$(ubus call "network.interface.$i" status 2>/dev/null | jsonfilter -e '@.up')" = "true" ] && return 0
    done
    return 1
}
