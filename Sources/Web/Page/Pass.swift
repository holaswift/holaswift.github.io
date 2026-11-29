// The in-person pass hangs from its strap: it can be pulled to either side, a little, and swings back when let go.

import HolaSwift
import JavaScriptKit

func setUpPass() {
    let hang = find(".ip-hang"), badge = find(".ip-badge"), pivot = find(".ip-pivot")
    guard hang.object != nil, badge.object != nil, pivot.object != nil else { return }
    let free = 9.0, most = 12.0             // degrees to either side: it follows the pointer up to `free`, then resists up to `most`
    let stiffness = 42.0, damping = 3.2     // of the swing back: about one swing a second, dying out in two or three
    var angle = 0.0, speed = 0.0, grab = 0.0, held = false, swinging = false, last = 0.0

    // on top of the resting tilt (and of the entrance swing), which CSS does with `rotate`
    func place() { hang.style.transform = .string("rotate(" + decimal2(angle) + "deg)") }

    /// Where the pointer is, as an angle around the top of the strap. Measured from `.ip-pivot`, which doesn't move.
    func pointerAngle(_ e: JSValue) -> Double {
        let p = Box(pivot)
        return decimal(global.Math.atan2(p.left - decimal(e.clientX), decimal(e.clientY) - p.top)) * 180 / Double.pi
    }

    func limited(_ a: Double) -> Double {
        let size = a < 0 ? -a : a
        guard size > free else { return a }
        return (a < 0 ? -1 : 1) * min(most, free + (size - free) * 0.25)
    }

    var frame: JSValue = .undefined
    frame = closure { timestamp in
        let now = decimal(timestamp), dt = min(0.032, max(0, (now - last) / 1000))
        last = now
        guard !held else { swinging = false; return }
        speed += (-stiffness * angle - damping * speed) * dt
        angle += speed * dt
        if angle > -0.02 && angle < 0.02 && speed > -0.2 && speed < 0.2 {
            angle = 0; speed = 0; swinging = false
            hang.style.transform = ""
            return
        }
        place()
        _ = global.requestAnimationFrame(frame)
    }

    func letGo() {
        guard held else { return }
        held = false
        _ = badge.classList.remove("held")
        if isStatic { angle = 0; hang.style.transform = ""; return }
        guard !swinging else { return }
        swinging = true; last = decimal(global.performance.now())
        _ = global.requestAnimationFrame(frame)
    }

    listen(badge, "pointerdown") { e in
        guard decimal(e.button) == 0 else { return }
        held = true; speed = 0
        grab = pointerAngle(e) - angle
        _ = badge.classList.add("held")
        if badge.object?["setPointerCapture"].function != nil { _ = badge.setPointerCapture(e.pointerId) }
    }
    listen(badge, "pointermove") { e in
        guard held else { return }
        angle = limited(pointerAngle(e) - grab)
        place()
    }
    listen(badge, "pointerup") { _ in letGo() }
    listen(badge, "pointercancel") { _ in letGo() }
    listen(badge, "lostpointercapture") { _ in letGo() }
    listen(badge, "dragstart") { e in _ = e.preventDefault() }   // or the browser drags the logo image away instead
}
