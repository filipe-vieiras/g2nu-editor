import G2NuKit
import SwiftUI

/// Dicas rápidas para quem está começando (faixa no topo do editor).
enum Tips {
    static let all: [(icon: String, text: String)] = [
        ("hand.draw", L("Arraste um knob para cima ou para baixo para mudar o valor. Clique duas vezes para levá-lo ao mínimo.")),
        ("power", L("Clique no footswitch (o botão de metal) do pedal para ligar ou desligar o módulo, como se pisasse nele. A chave no canto do cartão faz o mesmo.")),
        ("info.circle", L("Não sabe o que um efeito faz? Clique no ⓘ do cartão para ver a explicação do efeito e de cada knob.")),
        ("list.bullet", L("Clique num patch da lista para a pedaleira trocar para ele. A busca aceita nome ou número (ex.: D6).")),
        ("arrow.uturn.backward", L("As mudanças ficam num rascunho até você gravar. Trocar de patch sem gravar descarta tudo — use Reverter para desfazer.")),
        ("square.and.arrow.down", L("Gravar… (⌘S) salva o som na pedaleira. Gravar em outro número funciona como \"copiar para\".")),
        ("externaldrive", L("O app guarda seus patches originais e uma cópia antes de cada gravação. Para voltar atrás: Arquivo › Restaurar patches de um backup…")),
        ("arrow.counterclockwise.circle", L("Quer recomeçar do zero? Arquivo › Voltar ao padrão de fábrica… guia a restauração e guarda seus patches antes.")),
        ("dial.low", L("Comece pelo DRIVE: escolha o tipo de amplificador e acerte Gain, Tone e Level. Depois ajuste o EQ e só então os efeitos.")),
        ("waveform.path", L("Muito ruído com distorção alta? Ligue o ZNR e suba o THRSH até onde as notas não sejam cortadas.")),
        ("metronome", L("Valores \"♩ sinc\" em Time e Rate seguem o tempo (BPM) da pedaleira, definido no menu GLOBAL ou na tecla TAP.")),
        ("dial.medium", L("O cartão PEDAL escolhe o que o pedal de expressão controla: volume, wah, pitch etc.")),
        ("guitars", L("Tocando com fones ou na mesa de som? Ative o modo DIRECT na pedaleira para usar a simulação de gabinete (CAB).")),
    ]
}

struct TipsBanner: View {
    @AppStorage("showTips") private var showTips = true
    @AppStorage("tipIndex") private var index = 0
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        if showTips {
            let tip = Tips.all[((index % Tips.all.count) + Tips.all.count) % Tips.all.count]
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: tip.icon)
                    .font(.title2)
                    .foregroundStyle(.tint)
                    .frame(width: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Dica %ld de %ld", (index % Tips.all.count + Tips.all.count) % Tips.all.count + 1, Tips.all.count))
                        .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    Text(tip.text).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Button { index -= 1 } label: { Image(systemName: "chevron.left") }
                    .help(L("Dica anterior"))
                Button { index += 1 } label: { Image(systemName: "chevron.right") }
                    .help(L("Próxima dica"))
                Button(L("Ajuda")) { openWindow(id: "help") }
                Button { showTips = false } label: { Image(systemName: "xmark") }
                    .buttonStyle(.borderless)
                    .help(L("Ocultar dicas (reative em Ajuda › Mostrar dicas)"))
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color.accentColor.opacity(0.10)))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.accentColor.opacity(0.25)))
        }
    }
}

/// Tela de boas-vindas mostrada na primeira vez (e em Ajuda › Primeiros passos).
struct WelcomeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openWindow) private var openWindow

    private let steps: [(icon: String, title: String, text: String)] = [
        ("cable.connector", L("Conecte"), L("Ligue a G2Nu/G2.1Nu ao Mac pelo cabo USB. O editor encontra a pedaleira sozinho e lê os 100 patches de usuário (A0–J9).")),
        ("list.bullet", L("Escolha um patch"), L("Clique num patch na lista à esquerda; a pedaleira troca para ele na hora.")),
        ("slider.horizontal.3", L("Ajuste ouvindo"), L("Ligue e desligue módulos, troque o tipo de efeito e arraste os knobs. Tudo soa na pedaleira em tempo real.")),
        ("square.and.arrow.down", L("Grave"), L("Gostou? Gravar… (⌘S) salva na pedaleira. Não gostou? Reverter descarta as mudanças.")),
        ("externaldrive", L("Sem medo de errar"), L("O app guarda seus patches originais e uma cópia antes de cada gravação. Para voltar atrás: Arquivo › Restaurar patches de um backup…")),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text(L("Bem-vindo ao G2Nu Editor")).font(.title.weight(.semibold))
                Text(L("Crie e ajuste os sons da sua pedaleira pelo Mac, em cinco passos:"))
                    .foregroundStyle(.secondary)
            }
            ForEach(Array(steps.enumerated()), id: \.offset) { i, s in
                HStack(alignment: .top, spacing: 14) {
                    ZStack {
                        Circle().fill(Color.accentColor.opacity(0.15)).frame(width: 38, height: 38)
                        Image(systemName: s.icon).foregroundStyle(.tint)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(i + 1). \(s.title)").font(.headline)
                        Text(s.text).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            HStack {
                Button(L("Abrir a ajuda completa")) { openWindow(id: "help"); dismiss() }
                Spacer()
                Button(L("Começar")) { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.top, 4)
        }
        .padding(24)
        .frame(width: 500)
    }
}

/// Explicação do módulo, do efeito selecionado e de cada knob (botão ⓘ do cartão).
struct ModuleInfoPopover: View {
    let module: ModuleDef
    let effect: EffectType?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(module.key).font(.headline).foregroundStyle(module.tint)
            Text(EffectInfo.module(module.key)).fixedSize(horizontal: false, vertical: true)
            if let effect {
                Divider()
                Text(effect.name).font(.headline)
                let d = EffectInfo.effect(effect.name, module: module.key)
                if !d.isEmpty { Text(d).fixedSize(horizontal: false, vertical: true) }
                ForEach(effect.params, id: \.prm) { p in
                    let pd = EffectInfo.parameter(p.name, module: module.key, effect: effect.name)
                    if !pd.isEmpty {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(p.name).font(.callout.weight(.semibold)).frame(width: 56, alignment: .leading)
                            Text(pd).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
        .padding(16)
        .frame(width: 320, alignment: .leading)
    }
}
