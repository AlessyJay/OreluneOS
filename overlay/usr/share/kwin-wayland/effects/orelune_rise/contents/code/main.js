// Windows rise when they open, with a glint of moonlight going up over them, and set when they close.
// Which windows take part is decided as in KWin's own "scale" effect (SPDX-FileCopyrightText: 2018, 2021 Vlad Zahorodnii, GPL-2.0-or-later).
"use strict";

const ELSEWHERE = ["ksmserver ksmserver", "ksmserver-logout-greeter ksmserver-logout-greeter", "ksplashqml ksplashqml"]; // have an effect of their own

class RiseEffect {
    constructor() {
        try {
            this.shader = effect.addFragmentShader(Effect.MapTexture, "glint.frag");
        } catch (error) {
            this.shader = 0; // graphics older than OpenGL 3.1: without the glint
        }
        effect.animationEnded.connect(window => this.force(window, null));
        effects.windowAdded.connect(this.opened.bind(this));
        effects.windowClosed.connect(this.closed.bind(this));
        effects.windowDataChanged.connect(this.taken.bind(this));
    }

    force(window, on) {
        window.setData(Effect.WindowForceBackgroundContrastRole, on);
        window.setData(Effect.WindowForceBlurRole, on);
    }

    takesPart(window, role) {
        if (effects.hasActiveFullScreenEffect || !window.visible || effect.isGrabbed(window, role)
            || ELSEWHERE.includes(window.windowClass) || (window.windowClass === "spectacle org.kde.spectacle" && window.tag === "region-editor")) {
            return false;
        }
        // Panels and pop-ups of the desktop have no title bar, its dialogs do
        if (window.hasDecoration || window.windowClass.startsWith("plasmashell ")) {
            return window.hasDecoration;
        }
        return !window.popupWindow && !window.lockScreen && !window.outline && window.managed && (window.normalWindow || window.dialog);
    }

    opened(window) {
        if (!this.takesPart(window, Effect.WindowAddedGrabRole)) {
            return;
        }
        const animations = [
            { type: Effect.Translation, from: { value1: 0, value2: 44 }, to: { value1: 0, value2: 0 }, curve: QEasingCurve.OutQuint },
            { type: Effect.Scale, from: 0.94, to: 1, curve: QEasingCurve.OutQuint },
            { type: Effect.Opacity, from: 0, to: 1, curve: QEasingCurve.OutQuad, duration: animationTime(200) }
        ];
        if (this.shader) {
            animations.push({ type: Effect.ShaderUniform, fragmentShader: this.shader, uniform: "rise", from: 0, to: 1, curve: QEasingCurve.OutQuad });
        }
        this.force(window, true);
        // Drawing a new window for the first time can take a while. The delay keeps that out of the animation, which would otherwise jump to its end
        window.rising = animate({ window: window, duration: animationTime(460), delay: 30, animations: animations });
    }

    closed(window) {
        if (!this.takesPart(window, Effect.WindowClosedGrabRole) || window.skipsCloseAnimation) {
            return;
        }
        this.stop(window, "rising");
        this.force(window, true);
        window.setting = animate({ window: window, duration: animationTime(220), curve: QEasingCurve.InQuad, animations: [
            { type: Effect.Translation, from: { value1: 0, value2: 0 }, to: { value1: 0, value2: 36 } },
            { type: Effect.Scale, from: 1, to: 0.95 },
            { type: Effect.Opacity, from: 1, to: 0 }
        ] });
    }

    // Another effect wants to animate this window
    taken(window, role) {
        if (role === Effect.WindowAddedGrabRole && effect.isGrabbed(window, role)) {
            this.stop(window, "rising");
        } else if (role === Effect.WindowClosedGrabRole && effect.isGrabbed(window, role)) {
            this.stop(window, "setting");
        }
    }

    stop(window, which) {
        if (window[which]) {
            cancel(window[which]);
            delete window[which];
            this.force(window, null);
        }
    }
}

new RiseEffect();
