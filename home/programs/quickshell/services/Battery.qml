pragma Singleton

import Quickshell
import Quickshell.Services.UPower

Singleton {
    readonly property var device: UPower.displayDevice

    readonly property bool present: device.ready && device.isPresent
    readonly property int percentage: Math.round(device.percentage * 100)
    readonly property bool charging: device.state === UPowerDeviceState.Charging
        || device.state === UPowerDeviceState.FullyCharged
    readonly property bool low: !charging && percentage <= 20
}
