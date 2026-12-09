import QtQuick
import QtQuick.Layouts
import "../services"
import "../containers"
import "../"

RowLayout {
    anchors {
        right: parent.right
        verticalCenter: parent.verticalCenter
        rightMargin: 7
    }

    RoundedWrapper {
        Text {
            text: "CPU: " + Cpu.usage + "%"
            color: Colors.base16.base05
            font {
                bold: true
                pixelSize: 14
            }
        }
    }

    // A Loader keeps the Gpu singleton from being instantiated on hosts
    // without the GPU, so nvidia-smi is never spawned there.
    Loader {
        active: HostConfig.gpu
        visible: active
        sourceComponent: RoundedWrapper {
            Text {
                text: "GPU: " + Gpu.usage
                color: Colors.md3.primary
                font {
                    bold: true
                    pixelSize: 14
                }
            }
        }
    }

    RoundedWrapper {
        Text {
            text: "Mem: " + Mem.usage + "%"
            color: Colors.md3.tertiary
            font {
                bold: true
                pixelSize: 14
            }
        }
    }

    Loader {
        active: HostConfig.battery && Battery.present
        visible: active
        sourceComponent: RoundedWrapper {
            Text {
                text: "Bat: " + Battery.percentage + "%" + (Battery.charging ? " +" : "")
                color: Battery.low ? Colors.md3.error : Colors.md3.secondary
                font {
                    bold: true
                    pixelSize: 14
                }
            }
        }
    }
}
