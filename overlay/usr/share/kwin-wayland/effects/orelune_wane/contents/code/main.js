// A minimized window becomes a small moon, wanes and sets in the dock. Coming back, it waxes.
"use strict";

const MOON = 46; // its width when it reaches the dock

class WaneEffect {
    constructor() {
        try {
            this.shader = effect.addFragmentShader(Effect.MapTexture, "moon.frag");
        } catch (error) {
            this.shader = 0; // graphics older than OpenGL 3.1: the window only shrinks and fades
        }
        effect.animationEnded.connect(window => window.setData(Effect.WindowForceBlurRole, null));
        effects.windowAdded.connect(this.watch.bind(this));
        effects.stackingOrder.forEach(this.watch.bind(this));
    }

    watch(window) {
        window.minimizedChanged.connect(() => this.move(window));
    }

    move(window) {
        const down = window.minimized;
        const icon = window.iconGeometry;
        if (effects.hasActiveFullScreenEffect || !icon.width || !icon.height) {
            return;
        }
        // Changed their mind on the way: turn around
        if (window.moon && redirect(window.moon, window.moonDown === down ? Effect.Forward : Effect.Backward)) {
            return;
        }

        const from = window.geometry;
        const all = window.expandedGeometry; // with the shadow, this is what the shader sees
        const step = (type, rest, away, down1, up1, more) =>
            Object.assign({ type: type, from: down ? rest : away, to: down ? away : rest, curve: down ? down1 : up1 }, more);
        const shift = (x, y) => ({ value1: x, value2: y });
        // Sideways first and then down: an arc, like the moon's
        const animations = [
            step(Effect.Scale, 1, MOON / Math.min(from.width, from.height), QEasingCurve.InOutCubic, QEasingCurve.InOutCubic),
            step(Effect.Translation, shift(0, 0), shift(icon.x + icon.width / 2 - from.x - from.width / 2, 0), QEasingCurve.OutQuad, QEasingCurve.InQuad),
            step(Effect.Translation, shift(0, 0), shift(0, icon.y + icon.height / 2 - from.y - from.height / 2), QEasingCurve.InCubic, QEasingCurve.OutCubic)
        ];
        if (this.shader) {
            const uniform = (name, rest, away) =>
                step(Effect.ShaderUniform, rest, away, QEasingCurve.Linear, QEasingCurve.Linear, { fragmentShader: this.shader, uniform: name });
            const middleX = (from.x + from.width / 2 - all.x) / all.width;
            const middleY = (from.y + from.height / 2 - all.y) / all.height;
            animations.push(uniform("moon", 0, 1),
                uniform("middleX", middleX, middleX), uniform("middleY", middleY, middleY),
                uniform("halfX", from.width / all.width / 2, from.width / all.width / 2),
                uniform("halfY", from.height / all.height / 2, from.height / all.height / 2));
        } else {
            animations.push(step(Effect.Opacity, 1, 0, QEasingCurve.InCubic, QEasingCurve.OutCubic));
        }

        window.setData(Effect.WindowForceBlurRole, true);
        window.moonDown = down;
        window.moon = animate({ window: window, duration: animationTime(480), keepAlive: false, animations: animations });
    }
}

new WaneEffect();
