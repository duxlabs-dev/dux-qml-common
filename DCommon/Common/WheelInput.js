.pragma library

// Qt Wayland sends scroll phases only for the finger axis source; pixelDelta also comes with wheels from Qt 6.12 (qtbase d19bd66b4)
const NOTCH_ANGLE = 120;
const TOUCHPAD_STEP_PX = 40;

const Kind = Object.freeze({
    none: "none",
    touchpad: "touchpad",
    wheel: "wheel",
    highResWheel: "highResWheel"
});

function isTouchpad(wheel) {
    if (wheel.phase === Qt.NoScrollPhase)
        return false;
    return wheel.pixelDelta.x !== 0 || wheel.pixelDelta.y !== 0;
}

function verticalKind(wheel) {
    return axisKind(wheel, wheel.angleDelta.y);
}

function axisKind(wheel, angle) {
    if (isTouchpad(wheel))
        return Kind.touchpad;
    if (angle === 0)
        return Kind.none;
    return angle % NOTCH_ANGLE === 0 ? Kind.wheel : Kind.highResWheel;
}

function anyAxisDelta(wheel) {
    const point = isTouchpad(wheel) ? wheel.pixelDelta : wheel.angleDelta;
    return point.x || point.y;
}

function isHorizontal(wheel) {
    if (wheel.modifiers & Qt.ShiftModifier)
        return true;
    return Math.abs(wheel.angleDelta.x) > Math.abs(wheel.angleDelta.y);
}

function sidewaysDelta(wheel, notch) {
    if (isTouchpad(wheel))
        return dominantDelta(wheel.pixelDelta);
    return dominantDelta(wheel.angleDelta) / NOTCH_ANGLE * notch;
}

function accumulateSteps(currentDistance, delta, threshold) {
    if (delta === 0)
        return { steps: 0, distance: currentDistance };
    let next = (delta * currentDistance < 0 ? 0 : currentDistance) + delta;
    const steps = Math.trunc(next / threshold) || 0;
    if (steps !== 0)
        next -= steps * threshold;
    return { steps: steps, distance: next };
}

function verticalNotchSteps(wheel, currentDistance, notchAngle, touchpadThreshold) {
    const isTp = isTouchpad(wheel);
    const delta = isTp ? (wheel.pixelDelta.y !== 0 ? wheel.pixelDelta.y : wheel.angleDelta.y) : wheel.angleDelta.y;
    const threshold = isTp ? (touchpadThreshold || TOUCHPAD_STEP_PX) : (notchAngle || NOTCH_ANGLE);
    return accumulateSteps(currentDistance, delta, threshold);
}

// Velocity at lift time: samples older than the window are not part of the gesture's end
function flingVelocity(samples, now, windowMs, maxVelocity) {
    let first = 0;
    while (first < samples.length && now - samples[first].time >= windowMs)
        first++;
    if (samples.length - first < 2)
        return 0;
    const span = now - samples[first].time;
    if (span <= 0)
        return 0;
    let distance = 0;
    for (let i = first; i < samples.length; i++)
        distance += samples[i].delta;
    const velocity = distance / span * 1000;
    return Math.max(-maxVelocity, Math.min(maxVelocity, velocity));
}

function dominantDelta(point) {
    return Math.abs(point.x) > Math.abs(point.y) ? point.x : point.y;
}
