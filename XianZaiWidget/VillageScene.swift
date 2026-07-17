//
//  VillageScene.swift
//  XianZaiWidgetExtension
//
//  Watercolor-style widget background: an ink-brush house on a rocky
//  cliff beside a lake, under a cherry blossom branch. The sky, sun,
//  moon and lighting follow the real time of day.
//

import SwiftUI

enum Sky {
    static func hourFraction(of date: Date) -> Double {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        return Double(c.hour ?? 0) + Double(c.minute ?? 0) / 60
    }

    static func isNight(at h: Double, sunrise: Double, sunset: Double) -> Bool {
        h < sunrise || h >= sunset
    }

    /// Full daylight (past the dawn/dusk transitions) — when the sky is
    /// pale enough that ink-dark text reads better than white.
    static func isFullDaylight(at h: Double, sunrise: Double, sunset: Double) -> Bool {
        h >= sunrise + 1 && h < sunset - 1
    }

    static func gradient(at h: Double, sunrise: Double, sunset: Double) -> [Color] {
        switch h {
        case ..<(sunrise - 1): return night
        case ..<(sunrise + 1): return dawn
        case ..<(sunset - 1): return day
        case ..<(sunset + 1): return dusk
        default: return night
        }
    }

    private static let night = [Color(red: 0.09, green: 0.11, blue: 0.26), Color(red: 0.22, green: 0.26, blue: 0.44)]
    private static let dawn = [Color(red: 0.72, green: 0.62, blue: 0.72), Color(red: 0.98, green: 0.85, blue: 0.72)]
    private static let day = [Color(red: 0.72, green: 0.82, blue: 0.90), Color(red: 0.95, green: 0.95, blue: 0.92)]
    private static let dusk = [Color(red: 0.48, green: 0.42, blue: 0.60), Color(red: 0.95, green: 0.70, blue: 0.58)]
}

// Deterministic scatter for speckles, ripples and blossoms.
private func prand(_ n: Int, _ salt: Double) -> Double {
    abs((sin(Double(n) * 12.9898 + salt * 78.233) * 43758.5453).truncatingRemainder(dividingBy: 1))
}

private struct ScenePalette {
    let ink: Color
    let wall: Color
    let hillTop: Color
    let hillBottom: Color
    let grassLight: Color
    let blossoms: [Color]
    let lakeTop: Color
    let lakeBottom: Color
    let ripple: Color

    static let day = ScenePalette(
        ink: Color(red: 0.16, green: 0.18, blue: 0.24),
        wall: Color(red: 0.97, green: 0.91, blue: 0.76),
        hillTop: Color(red: 0.58, green: 0.72, blue: 0.47),
        hillBottom: Color(red: 0.30, green: 0.46, blue: 0.31),
        grassLight: Color(red: 0.72, green: 0.83, blue: 0.55),
        blossoms: [Color(red: 0.86, green: 0.24, blue: 0.30),
                   Color(red: 0.96, green: 0.50, blue: 0.55),
                   Color(red: 0.99, green: 0.75, blue: 0.78)],
        lakeTop: Color(red: 0.80, green: 0.87, blue: 0.92),
        lakeBottom: Color(red: 0.55, green: 0.68, blue: 0.80),
        ripple: Color(red: 0.35, green: 0.48, blue: 0.62)
    )

    static let night = ScenePalette(
        ink: Color(red: 0.05, green: 0.06, blue: 0.10),
        wall: Color(red: 0.11, green: 0.11, blue: 0.16),
        hillTop: Color(red: 0.13, green: 0.20, blue: 0.18),
        hillBottom: Color(red: 0.04, green: 0.09, blue: 0.09),
        grassLight: Color(red: 0.26, green: 0.36, blue: 0.28),
        blossoms: [Color(red: 0.55, green: 0.18, blue: 0.28),
                   Color(red: 0.66, green: 0.32, blue: 0.42),
                   Color(red: 0.78, green: 0.50, blue: 0.58)],
        lakeTop: Color(red: 0.10, green: 0.14, blue: 0.28),
        lakeBottom: Color(red: 0.04, green: 0.06, blue: 0.14),
        ripple: Color(white: 0.9)
    )
}

struct VillageScene: View {
    let date: Date
    var sunrise: Double = 6
    var sunset: Double = 18

    var body: some View {
        GeometryReader { geo in
            let h = Sky.hourFraction(of: date)
            let night = Sky.isNight(at: h, sunrise: sunrise, sunset: sunset)
            let palette: ScenePalette = night ? .night : .day
            let bodySize = min(geo.size.width, geo.size.height) * 0.22
            let celestial = celestialPosition(
                progress: night ? nightProgress(h) : (h - sunrise) / (sunset - sunrise),
                in: geo.size
            )
            ZStack {
                LinearGradient(colors: Sky.gradient(at: h, sunrise: sunrise, sunset: sunset),
                               startPoint: .top, endPoint: .bottom)
                WashView(night: night)
                if night {
                    StarsView()
                    MoonView(date: date)
                        .frame(width: bodySize, height: bodySize)
                        .position(celestial)
                } else {
                    SunView()
                        .frame(width: bodySize, height: bodySize)
                        .position(celestial)
                }
                BirdsView(palette: palette, night: night)
                LakeView(palette: palette)
                HillView(palette: palette)
                HouseView(palette: palette, night: night)
                BlossomView(palette: palette)
            }
        }
    }

    private func nightProgress(_ h: Double) -> Double {
        let nightLength = 24 - (sunset - sunrise)
        return h >= sunset ? (h - sunset) / nightLength : (h + 24 - sunset) / nightLength
    }

    // Travels the open sky right of the cliff: rises over the lake,
    // peaks upper-center, sets behind the distant mountain.
    private func celestialPosition(progress: Double, in size: CGSize) -> CGPoint {
        let t = min(max(progress, 0), 1)
        let x = size.width * (0.42 + 0.50 * t)
        let y = size.height * (0.64 - 0.46 * sin(.pi * t))
        return CGPoint(x: x, y: y)
    }
}

// Soft blurred blooms that give the sky a wet-paper wash feel.
private struct WashView: View {
    let night: Bool

    var body: some View {
        Canvas { ctx, size in
            let spots: [(CGFloat, CGFloat, CGFloat)] = [(0.55, 0.18, 0.34), (0.30, 0.42, 0.26), (0.80, 0.40, 0.30)]
            ctx.drawLayer { layer in
                layer.addFilter(.blur(radius: 12))
                for (x, y, r) in spots {
                    let d = r * size.width
                    layer.fill(
                        Path(ellipseIn: CGRect(x: x * size.width - d / 2, y: y * size.height - d / 2, width: d, height: d * 0.7)),
                        with: .color(.white.opacity(night ? 0.06 : 0.20))
                    )
                }
            }
        }
    }
}

private struct SunView: View {
    var body: some View {
        Circle()
            .fill(Color(red: 0.98, green: 0.78, blue: 0.38))
            .overlay(
                Circle()
                    .fill(Color(red: 1.0, green: 0.90, blue: 0.60))
                    .scaleEffect(0.7)
                    .offset(x: -1, y: -2)
                    .blur(radius: 2)
            )
            .clipShape(Circle())
            .shadow(color: Color(red: 0.98, green: 0.70, blue: 0.30).opacity(0.7), radius: 8)
    }
}

private struct MoonView: View {
    let date: Date

    // 0 = new moon, 0.5 = full moon, measured from a known new moon.
    private var phase: Double {
        let synodicMonth = 29.530588853
        let knownNewMoon = Date(timeIntervalSince1970: 947_182_440) // 2000-01-06 18:14 UTC
        let days = date.timeIntervalSince(knownNewMoon) / 86_400
        let p = (days / synodicMonth).truncatingRemainder(dividingBy: 1)
        return p < 0 ? p + 1 : p
    }

    var body: some View {
        GeometryReader { geo in
            let d = min(geo.size.width, geo.size.height)
            let illumination = (1 - cos(2 * .pi * phase)) / 2
            // Waxing moon is lit on the right, waning on the left.
            let direction: CGFloat = phase < 0.5 ? -1 : 1
            ZStack {
                Circle().fill(Color(red: 0.96, green: 0.84, blue: 0.55))
                Circle()
                    .fill(Color(red: 0.17, green: 0.17, blue: 0.28)) // earthshine, not pure black
                    .scaleEffect(0.96)
                    .offset(x: direction * d * illumination)
            }
            .clipShape(Circle())
        }
        .shadow(color: Color(red: 0.96, green: 0.85, blue: 0.55).opacity(0.5), radius: 6)
    }
}

private struct StarsView: View {
    var body: some View {
        Canvas { context, size in
            for i in 0..<26 {
                let x = prand(i, 1.1)
                let y = prand(i, 2.3) * 0.5
                let r = 0.8 + prand(i, 3.7) * 1.3
                let rect = CGRect(x: x * size.width, y: y * size.height, width: r, height: r)
                context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.35 + 0.6 * prand(i, 4.9))))
            }
        }
    }
}

// A few ink-stroke birds in daylight.
private struct BirdsView: View {
    let palette: ScenePalette
    let night: Bool

    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height
            if !night {
                for (bx, by) in [(0.60, 0.30), (0.67, 0.26), (0.73, 0.32)] {
                    var bird = Path()
                    let cx = bx * w
                    let cy = by * h
                    let s = 0.016 * w
                    bird.move(to: CGPoint(x: cx - s, y: cy))
                    bird.addQuadCurve(to: CGPoint(x: cx, y: cy), control: CGPoint(x: cx - s / 2, y: cy - s * 0.8))
                    bird.addQuadCurve(to: CGPoint(x: cx + s, y: cy), control: CGPoint(x: cx + s / 2, y: cy - s * 0.8))
                    ctx.stroke(bird, with: .color(palette.ink.opacity(0.7)), style: StrokeStyle(lineWidth: 1, lineCap: .round))
                }
            }
        }
    }
}

private struct LakeView: View {
    let palette: ScenePalette

    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height
            let top = 0.72 * h
            ctx.fill(
                Path(CGRect(x: 0, y: top, width: w, height: h - top)),
                with: .linearGradient(
                    Gradient(colors: [palette.lakeTop, palette.lakeBottom]),
                    startPoint: CGPoint(x: 0, y: top),
                    endPoint: CGPoint(x: 0, y: h)
                )
            )
            // The hill's soft reflection along the left bank.
            ctx.drawLayer { layer in
                layer.addFilter(.blur(radius: 4))
                layer.fill(
                    Path(ellipseIn: CGRect(x: -0.06 * w, y: top + 0.01 * h, width: 0.46 * w, height: (h - top) * 0.55)),
                    with: .color(palette.hillBottom.opacity(0.4))
                )
            }
            // Brush-stroke ripples.
            for i in 0..<10 {
                let y = top + (0.05 + prand(i, 3.1) * 0.85) * (h - top)
                let x = prand(i, 5.7) * 0.75 * w
                let len = (0.08 + prand(i, 7.3) * 0.22) * w
                let stroke = Path(roundedRect: CGRect(x: x, y: y, width: len, height: max(1, 0.006 * h)), cornerRadius: 1)
                ctx.fill(stroke, with: .color(palette.ripple.opacity(0.12 + 0.18 * prand(i, 9.9))))
            }
        }
    }
}

// The tail end of a larger hill entering from outside the left edge,
// sloping gently down to meet the water.
private struct HillShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: 0, y: 0.90 * h))
        p.addLine(to: CGPoint(x: 0, y: 0.58 * h))
        p.addCurve(to: CGPoint(x: 0.38 * w, y: 0.72 * h),
                   control1: CGPoint(x: 0.15 * w, y: 0.585 * h),
                   control2: CGPoint(x: 0.28 * w, y: 0.645 * h))
        p.addQuadCurve(to: CGPoint(x: 0.26 * w, y: 0.80 * h),
                       control: CGPoint(x: 0.37 * w, y: 0.78 * h))
        p.addQuadCurve(to: CGPoint(x: 0, y: 0.90 * h),
                       control: CGPoint(x: 0.12 * w, y: 0.86 * h))
        p.closeSubpath()
        return p
    }
}

private struct HillView: View {
    let palette: ScenePalette

    var body: some View {
        ZStack {
            HillShape()
                .fill(LinearGradient(colors: [palette.hillTop, palette.hillBottom],
                                     startPoint: .top, endPoint: .bottom))
            Canvas { ctx, size in
                let w = size.width
                let h = size.height
                // Grass-blade tufts.
                for i in 0..<30 {
                    let x = prand(i, 11.3) * 0.38 * w
                    let y = (0.60 + prand(i, 13.7) * 0.28) * h
                    var blade = Path()
                    blade.move(to: CGPoint(x: x, y: y))
                    blade.addLine(to: CGPoint(x: x + 1, y: y - (2.5 + prand(i, 15.1) * 3)))
                    let color = i % 2 == 0 ? palette.grassLight : palette.hillBottom
                    ctx.stroke(blade, with: .color(color.opacity(0.6 + 0.4 * prand(i, 17.9))),
                               style: StrokeStyle(lineWidth: 1, lineCap: .round))
                }
                // A few fallen blossom petals on the grass.
                for i in 0..<7 {
                    let x = (0.02 + prand(i, 41.3) * 0.32) * w
                    let y = (0.62 + prand(i, 43.7) * 0.24) * h
                    let r = 1.0 + prand(i, 45.1) * 1.4
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)),
                             with: .color(palette.blossoms[i % palette.blossoms.count].opacity(0.6)))
                }
            }
            .clipShape(HillShape())
        }
    }
}

// A small lakeside pavilion with a double-eave roof, nestled low on the
// hillside so the sky stays clear for the widget's text.
private struct HouseView: View {
    let palette: ScenePalette
    let night: Bool

    var body: some View {
        Canvas { ctx, size in
            // Horizontal dimensions use the smaller side so the house keeps
            // its proportions in the wide (medium) widget.
            let s = min(size.width, size.height)
            let h = size.height
            let amber = Color(red: 1.0, green: 0.78, blue: 0.40)

            ctx.fill(Path(CGRect(x: 0.045 * s, y: 0.68 * h, width: 0.16 * s, height: 0.10 * h)),
                     with: .color(palette.wall))
            ctx.fill(Path(roundedRect: CGRect(x: 0.105 * s, y: 0.705 * h, width: 0.04 * s, height: 0.075 * h), cornerRadius: 1),
                     with: .color(night ? amber : palette.ink.opacity(0.75)))
            for wx in [0.06, 0.165] {
                ctx.fill(Path(roundedRect: CGRect(x: wx * s, y: 0.71 * h, width: 0.025 * s, height: 0.025 * h), cornerRadius: 1),
                         with: .color(night ? amber : palette.ink.opacity(0.55)))
            }
            ctx.fill(roof(cx: 0.125 * s, baseY: 0.685 * h, halfWidth: 0.115 * s, rise: 0.055 * h),
                     with: .color(palette.ink))

            // Clerestory and upper eave.
            ctx.fill(Path(CGRect(x: 0.09 * s, y: 0.612 * h, width: 0.07 * s, height: 0.028 * h)),
                     with: .color(palette.wall))
            ctx.fill(roof(cx: 0.125 * s, baseY: 0.618 * h, halfWidth: 0.066 * s, rise: 0.046 * h),
                     with: .color(palette.ink))
        }
    }

    // Curved roof with upturned eave tips, drawn as a closed brush stroke.
    private func roof(cx: CGFloat, baseY: CGFloat, halfWidth: CGFloat, rise: CGFloat) -> Path {
        var p = Path()
        let tipY = baseY - rise * 0.65
        p.move(to: CGPoint(x: cx - halfWidth, y: tipY))
        p.addQuadCurve(to: CGPoint(x: cx, y: baseY - rise), control: CGPoint(x: cx - halfWidth * 0.5, y: baseY - rise * 0.05))
        p.addQuadCurve(to: CGPoint(x: cx + halfWidth, y: tipY), control: CGPoint(x: cx + halfWidth * 0.5, y: baseY - rise * 0.05))
        p.addQuadCurve(to: CGPoint(x: cx, y: baseY + rise * 0.15), control: CGPoint(x: cx + halfWidth * 0.5, y: baseY + rise * 0.1))
        p.addQuadCurve(to: CGPoint(x: cx - halfWidth, y: tipY), control: CGPoint(x: cx - halfWidth * 0.5, y: baseY + rise * 0.1))
        p.closeSubpath()
        return p
    }
}

// Cherry blossom branch arching in from the top-left, with paint splatter.
private struct BlossomView: View {
    let palette: ScenePalette

    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height

            var branch = Path()
            branch.move(to: CGPoint(x: -0.02 * w, y: 0.04 * h))
            branch.addQuadCurve(to: CGPoint(x: 0.30 * w, y: 0.14 * h), control: CGPoint(x: 0.16 * w, y: 0.02 * h))
            branch.addQuadCurve(to: CGPoint(x: 0.56 * w, y: 0.09 * h), control: CGPoint(x: 0.45 * w, y: 0.17 * h))
            ctx.stroke(branch, with: .color(palette.ink), style: StrokeStyle(lineWidth: max(1.4, 0.008 * w), lineCap: .round))

            var twig = Path()
            twig.move(to: CGPoint(x: 0.30 * w, y: 0.14 * h))
            twig.addQuadCurve(to: CGPoint(x: 0.38 * w, y: 0.27 * h), control: CGPoint(x: 0.30 * w, y: 0.23 * h))
            twig.move(to: CGPoint(x: 0.14 * w, y: 0.065 * h))
            twig.addQuadCurve(to: CGPoint(x: 0.09 * w, y: 0.18 * h), control: CGPoint(x: 0.14 * w, y: 0.14 * h))
            ctx.stroke(twig, with: .color(palette.ink), style: StrokeStyle(lineWidth: max(1, 0.005 * w), lineCap: .round))

            let clusters: [(x: CGFloat, y: CGFloat, spread: CGFloat)] = [
                (0.05, 0.06, 1.0), (0.16, 0.05, 1.2), (0.27, 0.12, 1.3),
                (0.40, 0.12, 1.0), (0.53, 0.09, 0.9), (0.37, 0.25, 0.8), (0.09, 0.17, 0.8),
            ]
            var n = 0
            for cluster in clusters {
                for _ in 0..<12 {
                    n += 1
                    let dx = (prand(n, 21.3) - 0.5) * 0.12 * w * cluster.spread
                    let dy = (prand(n, 23.7) - 0.5) * 0.10 * h * cluster.spread
                    let r = 1.4 + prand(n, 25.1) * 2.8
                    let color = palette.blossoms[n % palette.blossoms.count]
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: cluster.x * w + dx, y: cluster.y * h + dy, width: r, height: r)),
                        with: .color(color.opacity(0.65 + 0.35 * prand(n, 27.9)))
                    )
                }
            }

            // Loose petals drifting down toward the water.
            for i in 0..<12 {
                let x = (0.1 + prand(i, 31.3) * 0.75) * w
                let y = (0.30 + prand(i, 33.7) * 0.62) * h
                let r = 1.0 + prand(i, 35.1) * 1.6
                ctx.fill(
                    Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)),
                    with: .color(palette.blossoms[i % palette.blossoms.count].opacity(0.5))
                )
            }
        }
    }
}
