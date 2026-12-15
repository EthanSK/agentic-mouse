import SwiftUI

/// Carry the app icon’s indigo and its side-button grid across Controls and Setup.
/// Decorative colour lives behind the hardware, separate from real status and mode colours. — GPT-6.3 Astra
struct MouseControlSurface: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private var dark: Bool { scheme == .dark }

    var body: some View {
        ZStack(alignment: .top) {
            (dark ? Color(red: 0.085, green: 0.087, blue: 0.117) : Color(red: 0.94, green: 0.95, blue: 0.98))
            if !reduceTransparency && contrast == .standard {
                ZStack {
                    RadialGradient(colors: [Color.cyan.opacity(dark ? 0.20 : 0.15), .clear],
                                   center: UnitPoint(x: 0.12, y: 0.36), startRadius: 0, endRadius: 262)
                    RadialGradient(colors: [Color.indigo.opacity(dark ? 0.44 : 0.18), .clear],
                                   center: UnitPoint(x: 0.91, y: 0.40), startRadius: 0, endRadius: 242)
                    Canvas { context, size in
                        var dots = Path()
                        for row in stride(from: 5, to: size.height, by: 11) {
                            for col in stride(from: 5, to: size.width, by: 11) {
                                dots.addEllipse(in: CGRect(x: col, y: row, width: 1.25, height: 1.25))
                            }
                        }
                        context.fill(dots, with: .color(.primary.opacity(dark ? 0.16 : 0.13)))
                    }
                    .mask(LinearGradient(colors: [.white, .clear, .clear, .white], startPoint: .leading, endPoint: .trailing))
                }
                .frame(height: 306)
                .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .white, location: 0.31),
                                             .init(color: .white, location: 0.57), .init(color: .clear, location: 1)],
                                     startPoint: .top, endPoint: .bottom))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A mouse pointer inside a calibrated ring anchors the two banks of buttons.
/// The existing health symbol remains the only signal for readiness. — GPT-6.3 Astra
struct PointerReadout: View {
    let symbol: String
    let status: Color
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ZStack {
            Circle().fill(Color.indigo.opacity(0.10))
                .overlay(Circle().strokeBorder(.primary.opacity(0.12)))
            Circle().strokeBorder(.primary.opacity(0.29), style: StrokeStyle(lineWidth: 3, dash: [1, 4.55]))
                .padding(4)
            Image(systemName: "cursorarrow")
                .font(.system(size: 27, weight: .semibold))
                .foregroundStyle(scheme == .dark ? Color.white : Color.indigo)
                .shadow(color: .indigo.opacity(0.36), radius: 4, y: 1)
                .offset(x: -1, y: -1)
        }
        .frame(width: 60, height: 60)
        .overlay(alignment: .bottomTrailing) {
            Image(systemName: symbol).font(.system(size: 19, weight: .bold))
                .symbolRenderingMode(.palette)
                .foregroundStyle(Color.white, status)
                .padding(2)
                .background(Color(nsColor: .windowBackgroundColor), in: Circle())
        }
        .accessibilityHidden(true)
    }
}

struct MouseSectionHeading: View {
    let title: String
    let icon: String
    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: icon).foregroundStyle(.tint).frame(width: 16).accessibilityHidden(true)
            Text(title).font(.system(.headline, design: .rounded))
        }
    }
}
