import G2NuKit
import SwiftUI

/// Knob giratório: arraste para cima/baixo (ou role o trackpad) para mudar o valor.
/// Valores inteiros `0...max`; `label` formata o valor exibido.
struct KnobView: View {
    let title: String
    let value: Int
    let max: Int
    let tint: Color
    let label: (Int) -> String
    var hint: String = ""
    /// `.flat`: anel colorido (cabeçalho). `.pedal`: knob preto de pedal, com serigrafia na cor `ink`.
    enum Style { case flat, pedal(ink: Color) }
    var style: Style = .flat
    let onChange: (Int) -> Void

    @LocalState private var dragStart: Int?
    private var size: CGFloat { if case .pedal = style { 40 } else { 46 } }

    private var fraction: Double { max > 0 ? Double(value) / Double(max) : 0 }

    var body: some View {
        VStack(spacing: 4) {
            face
            .frame(width: size, height: size)
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { g in
                        let start = dragStart ?? value
                        if dragStart == nil { dragStart = value }
                        // ~150 pt de arraste cobrem a faixa inteira; mínimo de 1 passo a cada 3 pt.
                        let perPoint = Swift.max(Double(max) / 150.0, 1.0 / 3.0)
                        let delta = Int((-g.translation.height * perPoint).rounded())
                        set(start + delta)
                    }
                    .onEnded { _ in dragStart = nil }
            )
            .onTapGesture(count: 2) { set(0) }

            switch style {
            case .flat:
                Text(label(value))
                    .font(.system(.callout, design: .monospaced).weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            case .pedal(let ink):
                VStack(spacing: 1) {
                    Text(title.uppercased())
                        .font(.system(size: 8.5, weight: .heavy))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(label(value))
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .opacity(0.8)
                }
                .foregroundStyle(ink)
            }
        }
        .frame(width: { if case .pedal = style { 56 } else { 68 } }())
        .accessibilityElement()
        .accessibilityLabel(title)
        .accessibilityValue(label(value))
        .accessibilityAdjustableAction { dir in
            switch dir {
            case .increment: set(value + 1)
            case .decrement: set(value - 1)
            @unknown default: break
            }
        }
        .accessibilityHint(hint)
        .help((hint.isEmpty ? title : "\(title): \(hint)") + "\n" + L("Arraste para cima/baixo para ajustar; clique duas vezes para o mínimo."))
    }

    @ViewBuilder
    private var face: some View {
        switch style {
        case .pedal: pedalFace
        case .flat: flatFace
        }
    }

    /// Knob preto serrilhado, como nos pedais.
    private var pedalFace: some View {
        ZStack {
            Circle().fill(.black.opacity(0.45)).blur(radius: 2).offset(y: 2.5)
            // Saia serrilhada.
            Circle().fill(AngularGradient(colors: [Color(white: 0.3), Color(white: 0.06), Color(white: 0.22), Color(white: 0.04),
                                                   Color(white: 0.3), Color(white: 0.06), Color(white: 0.22), Color(white: 0.04), Color(white: 0.3)],
                                          center: .center))
            ForEach(0..<28, id: \.self) { i in
                Rectangle().fill(Color.white.opacity(0.1))
                    .frame(width: 1, height: size * 0.12)
                    .offset(y: -size * 0.44)
                    .rotationEffect(.degrees(Double(i) * 360 / 28))
            }
            // Tampa.
            Circle()
                .fill(RadialGradient(colors: [Color(white: 0.34), Color(white: 0.1), Color(white: 0.04)],
                                     center: UnitPoint(x: 0.38, y: 0.3), startRadius: 1, endRadius: size * 0.42))
                .padding(size * 0.13)
            Circle().strokeBorder(Color.white.opacity(0.12), lineWidth: 0.8).padding(size * 0.13)
            Capsule()
                .fill(Color.white)
                .frame(width: 2.5, height: size * 0.3)
                .offset(y: -size * 0.2)
                .rotationEffect(.degrees(-135 + 270 * fraction))
        }
    }

    private var flatFace: some View {
            ZStack {
                Circle()
                    .trim(from: 0.125, to: 0.875)
                    .stroke(Color.secondary.opacity(0.25), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(90))
                Circle()
                    .trim(from: 0.125, to: 0.125 + 0.75 * fraction)
                    .stroke(tint, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(90))
                Circle()
                    .fill(.background)
                    .shadow(color: .black.opacity(0.25), radius: 1.5, y: 1)
                    .padding(7)
                Capsule()
                    .fill(Color.primary.opacity(0.8))
                    .frame(width: 2.5, height: size * 0.22)
                    .offset(y: -size * 0.2)
                    .rotationEffect(.degrees(-135 + 270 * fraction))
            }
    }

    private func set(_ v: Int) {
        let c = Swift.min(Swift.max(v, 0), max)
        if c != value { onChange(c) }
    }
}
