// Changing between light and dark: the new look comes over the screen the way the phases go over the moon.
// It starts by itself whenever the colours of the system change from one to the other, whoever changed them.
#include <KConfigGroup>
#include <KConfigWatcher>
#include <KSharedConfig>
#include <QEasingCurve>
#include <QElapsedTimer>
#include <QTimer>

#include <core/output.h>
#include <core/rendertarget.h>
#include <core/renderviewport.h>
#include <effect/effect.h>
#include <effect/effecthandler.h>
#include <effect/effectwindow.h>
#include <effect/timeline.h>
#include <opengl/glframebuffer.h>
#include <opengl/glshader.h>
#include <opengl/glshadermanager.h>
#include <opengl/gltexture.h>
#include <opengl/glvertexbuffer.h>
#include <scene/workspacescene.h>

#include <algorithm>
#include <cmath>
#include <map>

using namespace std::chrono_literals;
using namespace Qt::StringLiterals;

namespace KWin
{
class PhasesEffect : public Effect
{
    Q_OBJECT

public:
    PhasesEffect()
        : m_colours(KSharedConfig::openConfig(u"kdeglobals"_s))
        , m_watcher(KConfigWatcher::create(m_colours))
        , m_dark(dark())
    {
        effects->makeOpenGLContextCurrent();
        m_shader = ShaderManager::instance()->generateShaderFromFile(ShaderTrait::MapTexture, QString(), u":/orelune_phases/phases.frag"_s);
        connect(m_watcher.data(), &KConfigWatcher::configChanged, this, &PhasesEffect::check);
        connect(effects, &EffectsHandler::screenRemoved, this, [this](LogicalOutput *screen) {
            effects->makeOpenGLContextCurrent();
            m_before.erase(screen);
        });
        m_waiting.setEasingCurve(QEasingCurve::OutCubic);
        m_time.setEasingCurve(QEasingCurve::InOutSine);
    }

    static bool supported()
    {
        return effects->isOpenGLCompositing() && effects->animationsSupported();
    }

    bool isActive() const override
    {
        return !m_before.empty() && !m_capturing;
    }

    void prePaintScreen(ScreenPrePaintData &data, std::chrono::milliseconds now) override
    {
        m_view = data.view;
        // Loading the wallpaper can hold up a frame. Then this waits too, instead of jumping ahead
        m_clock += std::min(now - m_last, std::chrono::milliseconds(34));
        m_last = now;
        m_waiting.advance(m_clock);
        if (m_ready) {
            m_time.advance(m_clock);
        }
        effects->prePaintScreen(data, now);
    }

    void paintScreen(const RenderTarget &target, const RenderViewport &viewport, int mask, const Region &region, LogicalOutput *screen) override
    {
        effects->paintScreen(target, viewport, mask, region, screen);
        const auto before = m_before.find(screen);
        if (before == m_before.end() || m_view->backendOutput() != screen->backendOutput()) {
            return;
        }

        const double scale = viewport.scale();
        const auto on = screen->geometryF();
        const QRectF area(on.x() * scale, on.y() * scale, on.width() * scale, on.height() * scale);
        GLVertexBuffer *corners = GLVertexBuffer::streamingBuffer();
        corners->reset();
        corners->setAttribLayout(std::span(GLVertexBuffer::GLVertex2DLayout), sizeof(GLVertex2D));
        const auto map = corners->map<GLVertex2D>(4);
        if (!map) {
            return;
        }
        for (int i = 0; i < 4; ++i) {
            const bool right = i & 1, bottom = i & 2;
            (*map)[i] = {.position = QVector2D(right ? area.right() : area.left(), bottom ? area.bottom() : area.top()), .texcoord = QVector2D(right, !bottom)};
        }
        corners->unmap();

        ShaderBinder binder(m_shader.get());
        m_shader->setUniform(GLShader::Mat4Uniform::ModelViewProjectionMatrix, viewport.projectionMatrix());
        m_shader->setUniform("size", QVector2D(area.width(), area.height()));
        m_shader->setUniform("phase", float(std::lerp(CRESCENT * m_waiting.value(), 1.0, m_time.value())));
        m_shader->setUniform("pixel", float(scale));
        m_shader->setUniform("night", m_dark ? 1.0f : 0.0f);
        glEnable(GL_BLEND);
        glBlendFunc(GL_ONE, GL_ONE_MINUS_SRC_ALPHA);
        before->second->bind();
        corners->bindArrays();
        corners->draw(GL_TRIANGLE_STRIP, 0, 4);
        corners->unbindArrays();
        before->second->unbind();
        glDisable(GL_BLEND);
    }

    void postPaintScreen() override
    {
        if (m_time.done()) {
            m_before.clear();
        }
        effects->addRepaintFull();
        effects->postPaintScreen();
    }

private:
    bool dark() const
    {
        return m_colours->group(u"Colors:Window"_s).readEntry("BackgroundNormal", QColor(Qt::white)).lightness() < 128;
    }

    void check()
    {
        if (dark() == m_dark) {
            return;
        }
        m_dark = !m_dark;
        const auto duration = std::chrono::milliseconds(int(animationTime(850ms)));
        if (duration <= 1ms || !m_before.empty() || !m_shader->isValid() || effects->hasActiveFullScreenEffect() || effects->isScreenLocked()) {
            return;
        }
        // The programs haven't drawn themselves anew yet, so this is still the old look
        const auto screens = effects->screens();
        for (LogicalOutput *screen : screens) {
            if (!busy(screen)) {
                capture(screen);
            }
        }
        // Behind the picture they do so now. The wallpaper is the last, up to a second later: until then only moonlight rises at the edge
        m_ready = false;
        m_waiting.reset();
        m_waiting.setDuration(LONGEST_WAIT);
        m_time.reset();
        m_time.setDuration(duration);
        const auto windows = effects->stackingOrder();
        for (EffectWindow *window : windows) {
            if (window->isDesktop()) {
                connect(window, &EffectWindow::windowDamaged, this, &PhasesEffect::desktopDrawn, Qt::UniqueConnection);
            }
        }
        m_since.start();
        QTimer::singleShot(LONGEST_WAIT, this, [this] {
            m_ready = true;
        });
        effects->addRepaintFull();
    }

    // The first times it only takes on the new colours
    void desktopDrawn()
    {
        if (m_since.durationElapsed() > 400ms) {
            m_ready = true;
        }
    }

    // A film or a game must not stand still
    static bool busy(LogicalOutput *screen)
    {
        const auto windows = effects->stackingOrder();
        return std::ranges::any_of(windows, [screen](const EffectWindow *window) {
            return window->isFullScreen() && window->screen() == screen && window->isOnCurrentDesktop() && !window->isMinimized();
        });
    }

    void capture(LogicalOutput *screen)
    {
        effects->makeOpenGLContextCurrent();
        auto picture = GLTexture::allocate(GL_RGBA16F, screen->pixelSize());
        if (!picture) {
            return;
        }
        picture->setFilter(GL_LINEAR);
        m_capturing = true;
        GLFramebuffer buffer(picture.get());
        RenderTarget target(&buffer, screen->blendingColor());
        Scene *scene = effects->scene();
        SceneView view(scene, screen, nullptr, nullptr);
        view.setViewport(screen->geometryF());
        view.setScale(screen->scale());
        scene->prePaint(&view);
        scene->paint(target, QPoint(), screen->geometry());
        scene->postPaint();
        m_capturing = false;
        m_before[screen] = std::move(picture);
    }

    KSharedConfig::Ptr m_colours;
    KConfigWatcher::Ptr m_watcher;
    bool m_dark;
    std::unique_ptr<GLShader> m_shader;
    std::map<LogicalOutput *, std::unique_ptr<GLTexture>> m_before;
    static constexpr auto LONGEST_WAIT = 1200ms;
    static constexpr double CRESCENT = 0.13; // how far it gets while waiting
    QElapsedTimer m_since;
    std::chrono::milliseconds m_clock{1};
    std::chrono::milliseconds m_last{0};
    TimeLine m_waiting;
    TimeLine m_time;
    RenderView *m_view = nullptr;
    bool m_ready = false;
    bool m_capturing = false;
};

KWIN_EFFECT_FACTORY_SUPPORTED(PhasesEffect, "metadata.json", return PhasesEffect::supported();)
}

#include "phases.moc"
