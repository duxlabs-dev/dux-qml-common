pragma Singleton

import QtQuick
import Quickshell

Singleton {
    function coefficients(stiffness, damping, mass, seconds) {
        return Quickshell.springCoefficients(stiffness, damping, mass, seconds);
    }

    function frameCoefficients(stiffness, damping, mass, frameTime) {
        return Quickshell.springFrameCoefficients(stiffness, damping, mass, frameTime);
    }
}
