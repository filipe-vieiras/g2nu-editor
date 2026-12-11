import G2NuKit
import SwiftUI

extension ModuleDef {
    var tint: Color {
        switch key {
        case "COMP": .teal
        case "EFX": .orange
        case "ZNR": .gray
        case "DRIVE": .red
        case "EQ": .yellow
        case "CAB": .brown
        case "MOD": .purple
        case "DELAY": .blue
        case "REVERB": .indigo
        default: .accentColor
        }
    }
}

/// Moldura comum dos cartões: cabeçalho (nome, ⓘ, chave), seletor e o desenho.
struct CardFrame<Header: View, Selector: View, Content: View>: View {
    let tint: Color
    let isOn: Bool
    @ViewBuilder let header: Header
    @ViewBuilder let selector: Selector
    @ViewBuilder let content: Content

    static var width: CGFloat { 236 }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 6) { header }
            selector
            content
                .frame(maxWidth: .infinity)
                .frame(height: 252)
        }
        .padding(12)
        .frame(width: Self.width, alignment: .top)
        .background(RoundedRectangle(cornerRadius: 14).fill(.background.secondary))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(isOn ? tint.opacity(0.75) : Color.secondary.opacity(0.25), lineWidth: 1.5))
    }
}

/// Um módulo da cadeia, desenhado como um pedal.
struct ModuleCard: View {
    let module: ModuleDef
    let patch: Patch
    let controller: PedalController
    @LocalState private var showInfo = false

    private var isOn: Bool { module.hasOnOff ? patch.isOn(module: module.index) : true }
    private var typeIndex: Int { patch.effectType(module: module.index) }
    private var effect: EffectType? { module.type(at: typeIndex) ?? module.types.first }
    private var description: String { effect.map { EffectInfo.effect($0.name, module: module.key) } ?? "" }

    var body: some View {
        CardFrame(tint: module.tint, isOn: isOn) {
            Text(module.displayName)
                .font(.headline)
                .foregroundStyle(isOn ? module.tint : .secondary)
            Button { showInfo.toggle() } label: { Image(systemName: "info.circle") }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .help(L("O que faz %@?", module.key + (effect.map { " / \($0.name)" } ?? "")))
                .popover(isPresented: $showInfo, arrowEdge: .bottom) { ModuleInfoPopover(module: module, effect: effect) }
            Spacer()
            if module.hasOnOff {
                Toggle(L("Ligado"), isOn: Binding(get: { isOn }, set: { controller.setOn($0, module: module.index) }))
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .labelsHidden()
                    .tint(module.tint)
                    .help(isOn ? L("Desligar %@", module.displayName) : L("Ligar %@", module.displayName))
            }
        } selector: {
            if module.hasTypeSelector {
                Picker(L("Tipo"), selection: Binding(get: { typeIndex }, set: { controller.setValue($0, module: module.index, prm: 1) })) {
                    ForEach(Array(module.types.enumerated()), id: \.offset) { i, t in
                        Text(t.name).tag(i)
                    }
                }
                .labelsHidden()
                .frame(maxWidth: .infinity)
                .help(description)
            } else {
                Text(effect?.name ?? "").font(.callout).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 22, alignment: .leading)
            }
        } content: {
            if module.key == "CAB" {
                VStack(spacing: 6) {
                    CabinetView(typeName: effect?.name ?? "")
                    Text(L("Usado no modo DIRECT da pedaleira"))
                        .font(.caption2).foregroundStyle(.secondary)
                }
                .help(description)
            } else {
                StompboxView(module: module, effect: effect, patch: patch, controller: controller, isOn: isOn)
                    .help(description)
            }
        }
    }
}

/// Pedal de expressão: alvo e faixa mín/máx (na unidade do parâmetro controlado).
struct PedalCard: View {
    let patch: Patch
    let controller: PedalController
    @LocalState private var showInfo = false

    var body: some View {
        let target = patch[PatchLayout.pedalTarget]
        let targetName = EffectCatalog.pedalTargets.indices.contains(target) ? EffectCatalog.pedalTargets[target] : "?"
        CardFrame(tint: .green, isOn: target != 0) {
            Text("PEDAL").font(.headline).foregroundStyle(target != 0 ? .green : .secondary)
            Button { showInfo.toggle() } label: { Image(systemName: "info.circle") }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .help(L("O que faz o pedal de expressão?"))
                .popover(isPresented: $showInfo, arrowEdge: .bottom) {
                    Text(L("O pedal de expressão (embutido na G2.1Nu, ou FP01/FP02 na entrada CONTROL IN da G2Nu) controla o volume ou um parâmetro do efeito escolhido.\n\nMín é o valor com o pedal para cima e Máx com o pedal para baixo. Se Mín for maior que Máx, o efeito fica invertido."))
                        .padding(16).frame(width: 300).fixedSize(horizontal: false, vertical: true)
                }
            Spacer()
        } selector: {
            Picker(L("Controla"), selection: Binding(get: { target }, set: { controller.setPedal(target: $0) })) {
                ForEach(Array(EffectCatalog.pedalTargets.enumerated()), id: \.offset) { i, n in Text(n).tag(i) }
            }
            .labelsHidden()
            .frame(maxWidth: .infinity)
        } content: {
            VStack(spacing: 6) {
                ExpressionPedalView(target: targetName, active: target != 0)
                    .help(L("Mín = pedal para cima, Máx = pedal para baixo."))
                if target != 0 {
                    HStack(spacing: 10) {
                        stepper(L("Mín"), field: PatchLayout.pedalMin) { controller.setPedal(min: $0) }
                        stepper(L("Máx"), field: PatchLayout.pedalMax) { controller.setPedal(max: $0) }
                    }
                } else {
                    Text(L("Escolha o que o pedal controla")).font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
    }

    private func stepper(_ title: String, field: PatchLayout.Field, set: @escaping (Int) -> Void) -> some View {
        // Faixa: VOLUME usa 0–100; os demais usam a unidade do parâmetro do efeito.
        let limit = patch[PatchLayout.pedalTarget] == 1 ? 100 : field.maxValue
        return HStack(spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text("\(patch[field])").font(.callout.monospacedDigit()).frame(minWidth: 30, alignment: .trailing)
            Stepper(title, value: Binding(get: { patch[field] }, set: { set(min($0, limit)) }), in: 0...limit)
                .labelsHidden()
        }
    }
}
