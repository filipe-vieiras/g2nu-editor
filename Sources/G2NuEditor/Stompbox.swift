import G2NuKit
import SwiftUI

// MARK: - Cores e estilo de cada pedal

extension ModuleDef {
    /// Cor do corpo do pedal.
    var pedalColor: Color {
        switch key {
        case "COMP": Color(red: 0.23, green: 0.64, blue: 0.86)
        case "EFX": Color(red: 0.96, green: 0.47, blue: 0.11)
        case "ZNR": Color(red: 0.42, green: 0.43, blue: 0.45)
        case "DRIVE": Color(red: 0.96, green: 0.74, blue: 0.10)
        case "EQ": Color(red: 0.86, green: 0.83, blue: 0.74)
        case "MOD": Color(red: 0.62, green: 0.47, blue: 0.88)
        case "DELAY": Color(red: 0.16, green: 0.58, blue: 0.47)
        case "REVERB": Color(red: 0.13, green: 0.42, blue: 0.86)
        default: Color(white: 0.3)
        }
    }

    /// Cor da serigrafia (textos) sobre o pedal.
    var pedalInk: Color {
        switch key {
        case "ZNR", "REVERB", "DELAY": Color.white
        default: Color(white: 0.1)
        }
    }

    var pedalSubtitle: String {
        switch key {
        case "COMP": "COMPRESSOR"
        case "EFX": "SPECIAL EFFECTS"
        case "ZNR": "NOISE REDUCTION"
        case "DRIVE": "AMP & DRIVE"
        case "EQ": "GRAPHIC EQUALIZER"
        case "MOD": "MODULATION"
        case "DELAY": "DIGITAL DELAY"
        case "REVERB": "REVERBERATION"
        default: ""
        }
    }
}

private func gray(_ w: Double, _ a: Double = 1) -> Color { Color(white: w, opacity: a) }

// MARK: - Pedal (stompbox)

/// Um módulo desenhado como um pedal de chão: knobs, LED, nome e footswitch.
struct StompboxView: View {
    let module: ModuleDef
    let effect: EffectType?
    let patch: Patch
    let controller: PedalController
    let isOn: Bool

    static let size = CGSize(width: 192, height: 232)

    var body: some View {
        let ink = module.pedalInk.opacity(isOn ? 1 : 0.65)
        ZStack {
            // Jacks de entrada e saída nas laterais.
            HStack { Jack(); Spacer(); Jack() }
                .frame(width: Self.size.width + 10)
                .offset(y: -Self.size.height * 0.12)

            VStack(spacing: 0) {
                controls(ink: ink)
                    .frame(height: 92, alignment: .top)
                    .padding(.top, 12)
                LED(isOn: isOn)
                    .padding(.vertical, 6)
                NamePlate(module: module, name: effect?.name ?? module.key, ink: ink)
                Spacer(minLength: 4)
                Footswitch(enabled: module.hasOnOff) {
                    controller.setOn(!isOn, module: module.index)
                }
                .help(isOn ? L("Clique para desligar %@ (como pisar no pedal)", module.displayName) : L("Clique para ligar %@ (como pisar no pedal)", module.displayName))
                .padding(.bottom, 12)
            }
            .frame(width: Self.size.width, height: Self.size.height)
            .background(
                PedalBody(color: module.pedalColor)
                    .saturation(isOn ? 1 : 0.05)
                    .brightness(isOn ? 0 : -0.12)
            )
        }
        .frame(width: Self.size.width + 10, height: Self.size.height)
        .animation(.easeOut(duration: 0.15), value: isOn)
    }

    @ViewBuilder
    private func controls(ink: Color) -> some View {
        if let effect, module.key == "EQ" {
            GraphicEQView(params: effect.params, ink: ink,
                          value: { patch.value(module: module.index, prm: $0) },
                          onChange: { prm, v in controller.setValue(v, module: module.index, prm: prm) })
        } else if let effect, !effect.params.isEmpty {
            HStack(alignment: .top, spacing: effect.params.count == 3 ? 4 : 14) {
                ForEach(effect.params, id: \.prm) { p in
                    KnobView(
                        title: p.name,
                        value: min(patch.value(module: module.index, prm: p.prm), p.max),
                        max: p.max,
                        tint: module.tint,
                        label: { p.display($0) },
                        hint: EffectInfo.parameter(p.name, module: module.key, effect: effect.name),
                        style: .pedal(ink: ink),
                        onChange: { controller.setValue($0, module: module.index, prm: p.prm) }
                    )
                }
            }
        } else {
            Text(L("SEM AJUSTES")).font(.system(size: 9, weight: .heavy)).foregroundStyle(ink.opacity(0.6))
                .frame(maxHeight: .infinity)
        }
    }
}

/// Corpo metálico pintado, com brilho no topo e sombra embaixo.
struct PedalBody: View {
    let color: Color
    var corner: CGFloat = 16

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
        shape
            .fill(color)
            .overlay(shape.fill(LinearGradient(colors: [.white.opacity(0.28), .white.opacity(0.04), .black.opacity(0.08), .black.opacity(0.32)],
                                               startPoint: .top, endPoint: .bottom)))
            .overlay(shape.fill(RadialGradient(colors: [.white.opacity(0.18), .clear], center: UnitPoint(x: 0.3, y: 0.15),
                                               startRadius: 2, endRadius: 140)))
            .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.08), .black.opacity(0.45)],
                                                       startPoint: .top, endPoint: .bottom), lineWidth: 1.5))
            .overlay(
                RoundedRectangle(cornerRadius: corner - 5, style: .continuous)
                    .strokeBorder(.black.opacity(0.12), lineWidth: 1)
                    .padding(5)
            )
            .shadow(color: .black.opacity(0.5), radius: 7, y: 5)
    }
}

struct Jack: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 2)
            .fill(LinearGradient(colors: [gray(0.85), gray(0.45), gray(0.7)], startPoint: .top, endPoint: .bottom))
            .frame(width: 9, height: 22)
            .overlay(RoundedRectangle(cornerRadius: 2).strokeBorder(.black.opacity(0.4), lineWidth: 0.5))
    }
}

struct LED: View {
    let isOn: Bool

    var body: some View {
        ZStack {
            Circle().fill(gray(0.12)).frame(width: 13, height: 13)
            Circle()
                .fill(isOn
                      ? RadialGradient(colors: [Color(red: 1, green: 0.75, blue: 0.7), Color(red: 1, green: 0.1, blue: 0.08), Color(red: 0.6, green: 0, blue: 0)],
                                       center: UnitPoint(x: 0.4, y: 0.35), startRadius: 0, endRadius: 6)
                      : RadialGradient(colors: [Color(red: 0.45, green: 0.12, blue: 0.12), Color(red: 0.2, green: 0.03, blue: 0.03)],
                                       center: UnitPoint(x: 0.4, y: 0.35), startRadius: 0, endRadius: 6))
                .frame(width: 9, height: 9)
                .shadow(color: isOn ? Color.red.opacity(0.9) : .clear, radius: 5)
        }
        .accessibilityLabel(isOn ? L("Ligado") : L("Desligado"))
    }
}

/// Nome do efeito serigrafado, com um detalhe gráfico por módulo.
struct NamePlate: View {
    let module: ModuleDef
    let name: String
    let ink: Color

    var body: some View {
        VStack(spacing: 2) {
            title
            Text(module.pedalSubtitle)
                .font(.system(size: 7.5, weight: .heavy))
                .tracking(1.2)
                .opacity(0.85)
        }
        .foregroundStyle(ink)
        .padding(.horizontal, 12)
    }

    private var label: some View {
        Text(name.uppercased())
            .font(.system(size: 22, weight: .black).italic())
            .lineLimit(1)
            .minimumScaleFactor(0.45)
    }

    @ViewBuilder
    private var title: some View {
        switch module.key {
        case "EFX":
            VStack(spacing: 3) {
                label
                Rectangle().frame(height: 3)
                Rectangle().frame(height: 1.5)
            }
        case "MOD":
            label
                .padding(.horizontal, 10)
                .padding(.vertical, 1)
                .background(
                    Rectangle().fill(.white.opacity(0.4))
                        .transformEffect(CGAffineTransform(a: 1, b: 0, c: -0.3, d: 1, tx: 8, ty: 0))
                )
        case "DELAY":
            ZStack {
                label.opacity(0.12).offset(x: 10)
                label.opacity(0.25).offset(x: 5)
                label
            }
        case "REVERB":
            label
                .padding(.bottom, 6)
                .background(alignment: .bottom) {
                    ZStack {
                        ForEach(0..<3) { i in
                            Circle()
                                .trim(from: 0.58, to: 0.92)
                                .stroke(ink.opacity(0.35 - Double(i) * 0.08), lineWidth: 1.5)
                                .frame(width: 120 + CGFloat(i) * 26, height: 120 + CGFloat(i) * 26)
                                .offset(y: 62 + CGFloat(i) * 13)
                        }
                    }
                    .frame(height: 10)
                }
        case "ZNR":
            label
                .padding(.horizontal, 10)
                .padding(.vertical, 2)
                .background(RoundedRectangle(cornerRadius: 3).fill(.black.opacity(0.35)))
        default:
            label
        }
    }
}

/// Footswitch metálico: clicar liga/desliga o módulo.
struct Footswitch: View {
    var enabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [gray(0.92), gray(0.55), gray(0.78)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 40, height: 40)
                    .shadow(color: .black.opacity(0.45), radius: 3, y: 2)
                Circle()
                    .fill(LinearGradient(colors: [gray(0.45), gray(0.85)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 31, height: 31)
                Circle()
                    .fill(RadialGradient(colors: [gray(0.98), gray(0.72), gray(0.5)], center: UnitPoint(x: 0.4, y: 0.35),
                                         startRadius: 1, endRadius: 13))
                    .frame(width: 24, height: 24)
                    .shadow(color: .black.opacity(0.35), radius: 1, y: 1)
            }
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(L("Footswitch: liga e desliga o módulo"))
    }
}

// MARK: - EQ gráfico

struct GraphicEQView: View {
    let params: [ParamDef]
    let ink: Color
    let value: (Int) -> Int
    let onChange: (Int, Int) -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(params, id: \.prm) { p in
                let v = min(value(p.prm), p.max)
                VStack(spacing: 2) {
                    Text(Self.short(p.name)).font(.system(size: 7.5, weight: .heavy))
                    EQSlider(value: v, max: p.max) { onChange(p.prm, $0) }
                        .help("\(p.name): \(p.display(v)) dB\n" + L("Arraste para ajustar; clique duas vezes para 0 dB."))
                    Text(p.display(v)).font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                }
                .frame(width: 25)
            }
            VStack(alignment: .leading) {
                Text("+12"); Spacer(); Text("0"); Spacer(); Text("-12")
            }
            .font(.system(size: 6.5, weight: .bold))
            .frame(height: 64)
            .padding(.top, 12)
            .padding(.leading, 2)
        }
        .foregroundStyle(ink)
    }

    static func short(_ name: String) -> String {
        name.replacingOccurrences(of: "kHz", with: "k").replacingOccurrences(of: "Hz", with: "")
    }
}

struct EQSlider: View {
    let value: Int
    let max: Int
    let onChange: (Int) -> Void
    private let height: CGFloat = 64
    private let cap: CGFloat = 9

    var body: some View {
        let f = max > 0 ? Double(value) / Double(max) : 0
        ZStack {
            // Marcas da escala.
            VStack(spacing: 0) {
                ForEach(0..<7) { i in
                    Rectangle().fill(gray(0.15, 0.55)).frame(width: i == 3 ? 14 : 9, height: 1)
                    if i < 6 { Spacer(minLength: 0) }
                }
            }
            .padding(.vertical, cap / 2)
            Capsule().fill(gray(0.1)).frame(width: 3)
            RoundedRectangle(cornerRadius: 2)
                .fill(LinearGradient(colors: [Color(red: 1, green: 0.85, blue: 0.35), Color(red: 0.92, green: 0.6, blue: 0.05)],
                                     startPoint: .top, endPoint: .bottom))
                .overlay(Rectangle().fill(.black.opacity(0.4)).frame(height: 1))
                .frame(width: 15, height: cap)
                .shadow(color: .black.opacity(0.45), radius: 1.5, y: 1)
                .offset(y: (0.5 - f) * (height - cap))
        }
        .frame(width: 22, height: height)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0).onChanged { g in
                let frac = 1 - (g.location.y - cap / 2) / (height - cap)
                set(Int((frac * Double(max)).rounded()))
            }
        )
        .onTapGesture(count: 2) { set(max / 2) }
        .accessibilityElement()
        .accessibilityValue("\(value - max / 2) dB")
        .accessibilityAdjustableAction { dir in
            switch dir {
            case .increment: set(value + 1)
            case .decrement: set(value - 1)
            @unknown default: break
            }
        }
    }

    private func set(_ v: Int) {
        let c = Swift.min(Swift.max(v, 0), max)
        if c != value { onChange(c) }
    }
}

// MARK: - Gabinete

struct CabinetView: View {
    let typeName: String

    var body: some View {
        ZStack {
            // Alça.
            Capsule().fill(LinearGradient(colors: [gray(0.25), gray(0.05)], startPoint: .top, endPoint: .bottom))
                .frame(width: 70, height: 12)
                .overlay(Capsule().strokeBorder(gray(0.35), lineWidth: 1))
                .offset(y: -100)
            ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(LinearGradient(colors: [gray(0.2), gray(0.09)], startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(gray(0.4), lineWidth: 1))
                .shadow(color: .black.opacity(0.5), radius: 7, y: 5)
            // Tela (grille cloth).
            Canvas { ctx, size in
                var p = Path()
                var x: CGFloat = -size.height
                while x < size.width {
                    p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x + size.height, y: size.height))
                    p.move(to: CGPoint(x: x + size.height, y: 0)); p.addLine(to: CGPoint(x: x, y: size.height))
                    x += 4
                }
                ctx.stroke(p, with: .color(.white.opacity(0.06)), lineWidth: 1)
            }
            .background(gray(0.13))
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(
                LinearGradient(colors: [gray(0.75), gray(0.35)], startPoint: .top, endPoint: .bottom), lineWidth: 2.5))
            .padding(17)
            // Cantoneiras.
            ForEach(0..<4) { i in
                RoundedRectangle(cornerRadius: 3)
                    .fill(LinearGradient(colors: [gray(0.85), gray(0.45)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 14, height: 14)
                    .offset(x: (i % 2 == 0 ? -1 : 1) * 85, y: (i < 2 ? -1 : 1) * 90)
            }
            }
            .frame(height: 194)
            .offset(y: 8)
            VStack(spacing: 3) {
                Text("CABINET")
                    .font(.system(size: 22, weight: .black).italic())
                    .foregroundStyle(LinearGradient(colors: [gray(0.95), gray(0.65)], startPoint: .top, endPoint: .bottom))
                Text(typeName.uppercased())
                    .font(.system(size: 8, weight: .heavy))
                    .tracking(1.5)
                    .foregroundStyle(gray(0.75))
            }
            .shadow(color: .black.opacity(0.6), radius: 1, y: 1)
        }
        .frame(width: 184, height: 210)
    }
}

// MARK: - Pedal de expressão

struct ExpressionPedalView: View {
    let target: String
    let active: Bool

    var body: some View {
        ZStack(alignment: .bottom) {
            // Base.
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(LinearGradient(colors: [gray(0.22), gray(0.06)], startPoint: .top, endPoint: .bottom))
                .frame(width: 168, height: 46)
                .shadow(color: .black.opacity(0.5), radius: 6, y: 4)
            // Plataforma com borracha.
            ZStack {
                TreadleShape()
                    .fill(LinearGradient(colors: [gray(0.34), gray(0.16)], startPoint: .top, endPoint: .bottom))
                Canvas { ctx, size in
                    var p = Path()
                    var y: CGFloat = 10
                    while y < size.height - 12 {
                        p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: size.width, y: y))
                        y += 5
                    }
                    ctx.stroke(p, with: .color(.black.opacity(0.45)), lineWidth: 1.5)
                    ctx.stroke(p.offsetBy(dx: 0, dy: 1.5), with: .color(.white.opacity(0.07)), lineWidth: 1)
                }
                .clipShape(TreadleShape())
                TreadleShape().stroke(gray(0.5), lineWidth: 1)
            }
            .frame(width: 140, height: 168)
            .rotation3DEffect(.degrees(10), axis: (x: 1, y: 0, z: 0), anchor: .bottom, perspective: 0.5)
            .shadow(color: .black.opacity(0.45), radius: 5, y: 4)
            .padding(.bottom, 18)
            // Plaqueta com o destino.
            Text(target.uppercased())
                .font(.system(size: 12, weight: .black).italic())
                .foregroundStyle(gray(0.12))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .frame(width: 96)
                .background(RoundedRectangle(cornerRadius: 3).fill(
                    LinearGradient(colors: [gray(0.92), gray(0.62)], startPoint: .top, endPoint: .bottom)))
                .padding(.bottom, 40)
        }
        .frame(width: 184, height: 200)
        .saturation(active ? 1 : 0)
        .opacity(active ? 1 : 0.55)
    }
}

/// Plataforma do pedal: um pouco mais estreita em cima.
struct TreadleShape: Shape {
    func path(in r: CGRect) -> Path {
        let inset = r.width * 0.07
        return Path { p in
                p.move(to: CGPoint(x: r.minX + inset, y: r.minY + 8))
                p.addQuadCurve(to: CGPoint(x: r.minX + inset + 10, y: r.minY), control: CGPoint(x: r.minX + inset, y: r.minY))
                p.addLine(to: CGPoint(x: r.maxX - inset - 10, y: r.minY))
                p.addQuadCurve(to: CGPoint(x: r.maxX - inset, y: r.minY + 8), control: CGPoint(x: r.maxX - inset, y: r.minY))
                p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - 8))
                p.addQuadCurve(to: CGPoint(x: r.maxX - 8, y: r.maxY), control: CGPoint(x: r.maxX, y: r.maxY))
                p.addLine(to: CGPoint(x: r.minX + 8, y: r.maxY))
                p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - 8), control: CGPoint(x: r.minX, y: r.maxY))
                p.closeSubpath()
            }
    }
}
