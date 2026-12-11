import G2NuKit
import SwiftUI

/// Conteúdo da ajuda, baseado no manual de operação da G2Nu/G2.1Nu
/// (Manual/G2Nu_G21Nu_0.pdf) e adaptado ao editor.
enum HelpTopic: String, CaseIterable, Identifiable {
    case start, concepts, screen, editing, saving, files, pedal, songPedal, effects, onDevice, trouble

    var id: String { rawValue }

    var title: String {
        switch self {
        case .start: "Primeiros passos"
        case .concepts: "Conceitos: patch, banco, módulo"
        case .screen: "Conhecendo a tela"
        case .editing: "Editando um som"
        case .saving: "Gravando e revertendo"
        case .files: "Backup, restauração e fábrica"
        case .pedal: "Pedal de expressão"
        case .songPedal: "Pedal da Música"
        case .effects: "Módulos e efeitos"
        case .onDevice: "Recursos da pedaleira"
        case .trouble: "Solução de problemas"
        }
    }

    var icon: String {
        switch self {
        case .start: "figure.walk"
        case .concepts: "books.vertical"
        case .screen: "macwindow"
        case .editing: "slider.horizontal.3"
        case .saving: "square.and.arrow.down"
        case .files: "externaldrive"
        case .pedal: "dial.medium"
        case .songPedal: "music.note.list"
        case .effects: "guitars"
        case .onDevice: "tuningfork"
        case .trouble: "wrench.and.screwdriver"
        }
    }

    /// Blocos de texto: parágrafos, títulos (prefixo "## ") e itens (prefixo "• ").
    var blocks: [String] {
        switch self {
        case .start: [
            "Bem-vindo! Este editor controla a sua Zoom G2Nu ou G2.1Nu pelo cabo USB. Tudo que você muda aqui acontece na hora na pedaleira — dá para ouvir enquanto ajusta.",
            "## Em 5 passos",
            "• 1. Ligue a pedaleira ao Mac pelo cabo USB. Com o botão POWER desligado ela funciona com a energia do USB; você também pode usar a fonte AD-16.",
            "• 2. Abra o editor. Ele encontra a pedaleira sozinho e lê os 100 patches de usuário (A0 a J9). A barra embaixo da lista mostra o progresso.",
            "• 3. Clique num patch da lista: a pedaleira troca para ele e a cadeia de efeitos aparece à direita.",
            "• 4. Toque e ajuste: ligue ou desligue módulos, troque o tipo de efeito e gire os knobs arrastando com o mouse para cima ou para baixo.",
            "• 5. Gostou? Use Gravar… (⌘S) para salvar na memória da pedaleira. Se não gostou, Reverter descarta as mudanças.",
            "## Antes de começar",
            "• Seus patches originais são guardados automaticamente na primeira conexão. Para voltar a eles, use Arquivo › Restaurar patches de um backup….",
            "• Abaixe o volume do amplificador ao trocar de patch ou mexer no Gain e no Level, para evitar sustos.",
            "• Fones ou mesa de som? Ative o modo DIRECT na pedaleira (tecla DIRECT): ele usa a simulação de gabinete (módulo CAB).",
        ]
        case .concepts: [
            "## Patch",
            "Um patch é um som completo: quais módulos estão ligados, o tipo de cada efeito e a posição de cada knob, além do nome e do volume do patch.",
            "## Bancos",
            "Os patches ficam em bancos de 10. A pedaleira tem 10 bancos de usuário (A a J, patches A0 a J9), que você pode editar e gravar, e 10 bancos de preset (00 a 99), só de leitura. O editor trabalha com os bancos de usuário. De fábrica, eles vêm iguais aos presets.",
            "## Módulos e cadeia",
            "Cada módulo é como um pedal dentro da pedaleira. O sinal passa por eles nesta ordem: COMP → EFX → ZNR → DRIVE → EQ → (CAB) → MOD → DELAY → REVERB. Até 8 módulos funcionam ao mesmo tempo.",
            "## Tipo de efeito e parâmetros",
            "Vários módulos oferecem tipos diferentes: o MOD, por exemplo, pode ser Chorus, Flanger, Delay e outros. Os parâmetros são os knobs de cada tipo, e mudam quando você troca o tipo.",
        ]
        case .screen: [
            "## Lista de patches (à esquerda)",
            "• Mostra os 100 patches de usuário com o nome gravado na pedaleira.",
            "• Clique para trocar de patch. Use a busca para achar pelo nome ou número (ex.: \"D6\").",
            "• Um ponto laranja indica que o patch atual tem alterações ainda não gravadas.",
            "## Cabeçalho",
            "• Nome do patch (até 8 caracteres) e o knob Patch Level, o volume geral do patch.",
            "• Reverter descarta as mudanças; Gravar… salva na pedaleira.",
            "## Cadeia de efeitos",
            "• Cada módulo aparece como um pedal, na ordem do sinal. O menu acima do pedal escolhe o tipo de efeito; o nome do efeito fica escrito no pedal.",
            "• Clique no footswitch (o botão de metal embaixo) ou na chave no canto do cartão para ligar e desligar. O LED vermelho acende quando o módulo está ligado.",
            "• No EQ, arraste os controles deslizantes de cada banda. O CAB aparece como um gabinete e o PEDAL como um pedal de expressão.",
            "• Clique no ⓘ de um cartão para ver o que o efeito faz e para que serve cada knob.",
            "• Pedais desligados ficam cinza, com o LED apagado, mas você ainda pode ajustá-los.",
            "## Barra de ferramentas e menus",
            "• ↻ Atualizar relê o patch da pedaleira. O menu Arquivo tem backup, exportação e importação de patches. O menu Pedaleira tem reconectar e reler a lista.",
        ]
        case .editing: [
            "## Knobs",
            "• Arraste para cima para aumentar e para baixo para diminuir. Com o VoiceOver, use as setas. O valor aparece embaixo do nome do knob.",
            "• Clique duas vezes para levar ao mínimo.",
            "• Passe o mouse sobre um knob para ver o que ele faz.",
            "## Ligar, desligar e trocar o tipo",
            "• O footswitch de cada pedal (ou a chave no topo do cartão) liga e desliga o módulo, como pisar num pedal.",
            "• Ao trocar o tipo de efeito, a pedaleira volta os knobs daquele módulo para os valores padrão do novo tipo.",
            "## Nome e volume",
            "• Digite o nome e tecle Enter. A pedaleira aceita letras sem acento, números, espaço e alguns símbolos (! # $ % & ' ( ) + , - . ; = @ [ ] ^ _ ` { } ~).",
            "• Patch Level ajusta o volume do patch (2 a 100). Para mexer no volume de todos os patches, use o Master Level no menu GLOBAL da pedaleira.",
            "## Também funciona ao contrário",
            "Se você girar um knob na própria pedaleira, o editor acompanha. Ao trocar de patch pelos footswitches, a tela também atualiza.",
            "## Valores \"♩ sinc\"",
            "Alguns knobs de tempo (Time) e velocidade (Rate) passam do último valor numérico para figuras musicais sincronizadas ao tempo da pedaleira (BPM do menu GLOBAL ou da tecla TAP). O editor mostra esses valores como \"♩ sinc 1\", \"♩ sinc 2\" e assim por diante.",
        ]
        case .saving: [
            "As mudanças feitas no editor ficam num rascunho (o \"buffer de edição\" da pedaleira). Se você trocar de patch sem gravar, elas se perdem — assim como na própria pedaleira.",
            "## Gravar",
            "• Clique em Gravar… (⌘S), escolha o destino (A0–J9) e confirme.",
            "• Gravar em outro número funciona como \"copiar para\": o patch de destino é substituído e o original continua onde estava.",
            "• Depois de gravar, o editor relê o patch na pedaleira e confirma na barra de status (\"gravado e conferido\").",
            "## Reverter",
            "Descarta as alterações e recarrega o patch como está gravado.",
            "## Cuidado",
            "Gravar substitui o patch de destino. Antes de cada gravação, o app guarda uma cópia automática: para desfazer, use Arquivo › Restaurar patches de um backup….",
        ]
        case .files: [
            "## Backups automáticos",
            "Você não precisa lembrar de fazer backup: o app guarda cópias sozinho, na pasta Backups do app (Arquivo › Mostrar backups no Finder).",
            "• Originais: na primeira vez que o app lê a pedaleira, ele guarda os 100 patches como estavam. Essa cópia nunca é substituída.",
            "• Automáticos: uma cópia a cada conexão, antes de cada gravação e antes e depois de cada restauração, só quando algo mudou. O app mantém as 60 mais recentes.",
            "## Restaurar patches",
            "Arquivo › Restaurar patches de um backup… mostra os patches do backup escolhido ao lado dos que estão na pedaleira. Os diferentes já vêm marcados. Escolha os que quer de volta e confirme. Cada patch gravado é relido para conferir.",
            "• Funciona com os originais, com a cópia de fábrica, com qualquer cópia automática ou com um arquivo exportado (botão Outro arquivo…).",
            "• Antes de restaurar, o app guarda o estado atual, então uma restauração também pode ser desfeita.",
            "## Voltar ao padrão de fábrica",
            "Arquivo › Voltar ao padrão de fábrica… abre um assistente. Os sons de fábrica ficam nos bancos de preset, que não podem ser lidos pelo USB. Por isso quem faz a restauração é a própria pedaleira (ALL INITIALIZE), e ela substitui todos os patches A0–J9.",
            "• 1. O app guarda uma cópia dos seus patches.",
            "• 2. Você desconecta a pedaleira, segura STORE/SWAP, liga de novo e confirma com STORE/SWAP.",
            "• 3. O app percebe a volta da pedaleira, lê os patches de fábrica e guarda uma cópia deles.",
            "• 4. Se quiser, traga de volta alguns dos seus patches antigos.",
            "Depois disso, o assistente também permite voltar só alguns patches ao padrão de fábrica, sem apagar os outros.",
            "## Exportar e abrir arquivos",
            "• Arquivo › Exportar backup dos 100 patches… (⇧⌘E) salva uma cópia onde você quiser, por exemplo num pen drive ou na nuvem.",
            "• Arquivo › Exportar patch atual… (⌘E) salva o som em edição, com as alterações.",
            "• Arquivo › Abrir patch… (⌘O) carrega um patch de arquivo no editor. Ele só vai para a memória da pedaleira quando você usar Gravar….",
        ]
        case .pedal: [
            "O cartão PEDAL define o que o pedal de expressão controla neste patch: o embutido na G2.1Nu ou um FP01/FP02 ligado na entrada CONTROL IN da G2Nu.",
            "## Destinos",
            "• OFF: o pedal não faz nada neste patch.",
            "• VOLUME: o pedal controla o volume. O volume nunca passa do definido pelo Master Level e pelo Patch Level.",
            "• EFX, DRIVE, MOD, DELAY ou REVERB: o pedal controla um parâmetro do efeito escolhido naquele módulo. Por exemplo, a frequência do PedalCry (wah) ou o Bend do PDL Pitch.",
            "## Mín e Máx",
            "• Mín é o valor com o pedal todo para cima; Máx é o valor com o pedal todo para baixo.",
            "• Mín pode ser maior que Máx: aí o efeito fica no máximo com o pedal levantado.",
            "• Na G2.1Nu, empurrar o pedal além do fim do curso liga e desliga o módulo controlado (exceto em VOLUME).",
        ]
        case .songPedal: [
            "O Pedal da Música cria um timbre a partir de um clipe do YouTube: o app escuta a música, monta um patch aproximado para a G2Nu e desenha um pedal inspirado na banda. Tudo acontece no Mac, sem internet além do vídeo e sem custo.",
            "## Como usar",
            "• Clique em Pedal da Música na barra de ferramentas (ou Pedaleira › Criar pedal de uma música…, ⇧⌘M).",
            "• Cole o link do clipe e clique em Carregar. Confira o nome da banda ou artista: o app sugere um a partir do título.",
            "• Clique em Escutar e criar pedal. O clipe toca no player oficial do YouTube e o app escuta 45 segundos (só conta enquanto ele toca). Escolha um trecho com a guitarra em destaque. Dá para encerrar antes com Já basta.",
            "• O pedal aparece na hora. Clique no footswitch dele (ou em Ouvir na pedaleira) para carregar o timbre na G2Nu.",
            "• Gostou? Clique em Gravar… no cartão do pedal (ou em Gravar num patch…, logo depois de criar). Escolha o nome que vai aparecer no visor (até 8 letras) e o patch de destino: os mesmos A0–J9 da lista à esquerda. O que estava nesse patch é substituído, mas o app guarda uma cópia antes (Arquivo › Restaurar patches de um backup… desfaz).",
            "• Depois de gravar, o patch fica selecionado na pedaleira e o cartão mostra onde o pedal está gravado (ex.: \"Gravado no patch B3\"). Se você girar os knobs do pedal depois, ele avisa que há mudanças ainda não gravadas.",
            "• Só ouvir não grava nada: o footswitch do pedal carrega o timbre na pedaleira temporariamente; ao trocar de patch, ele some.",
            "## Como o timbre é montado",
            "• Estilo: o app tem uma tabela com centenas de bandas e artistas, nacionais e internacionais, cada um ligado a um estilo (metal, hard rock, grunge, blues, funk, reggae, MPB…). Cada estilo tem um timbre-base: tipo de amplificador, ganho, EQ, modulação, delay e reverb típicos.",
            "• Banda fora da tabela: o app procura pistas no título do vídeo (\"acústico\", \"blues\", \"metal\"…) e, se não achar, deduz o estilo pelo som do clipe.",
            "• Áudio: o ganho segue o quanto o som é saturado; o Tone segue o brilho; o EQ pega parte do equilíbrio de graves e agudos; o delay entra no tempo da música (BPM); reverb e delay crescem com a ambiência medida; estéreo largo em som limpo liga um chorus.",
            "• As medições são da mix inteira, com bateria e voz, então pesam menos quando a banda é conhecida.",
            "• Use Criar sem escutar quando não quiser dar permissão de áudio: o timbre sai só do estilo.",
            "## A área Pedais de músicas",
            "• Fica abaixo da cadeia de efeitos, na janela principal. Cada pedal tem três knobs escolhidos para o estilo; girá-los muda o timbre salvo (e a pedaleira, se ele estiver carregado).",
            "• O ⓘ explica o timbre: cadeia de efeitos, motivos de cada escolha e dicas de como tocar.",
            "• O LED aceso mostra qual pedal está carregado agora. Ele apaga quando você troca de patch.",
            "## O visual do pedal",
            "• As cores vêm da capa do clipe (a mais viva vira o corpo; a mais diferente, os detalhes). Fonte, acabamento e grafismos seguem o clima do estilo. O nome sai do título da música.",
            "• Nada de logotipos ou marcas: é um pedal original inspirado na banda.",
            "## Permissão e privacidade",
            "• Na primeira escuta o macOS pede para o app captar o áudio do sistema. Se negar sem querer, libere em Ajustes do Sistema › Privacidade e Segurança › Gravação de Tela e Áudio do Sistema.",
            "• O áudio é analisado na memória e descartado: nada é gravado nem enviado para lugar nenhum.",
            "• Feche outros sons (outros vídeos, notificações) durante a escuta: o app ouve tudo que o Mac toca.",
            "## Limites",
            "• É uma aproximação: guitarra, captadores, amplificador e mixagem da gravação mudam muito o som, e o app conhece estilos, não o equipamento exato de cada música. Use o pedal como ponto de partida e ajuste no ouvido.",
        ]
        case .effects:
            EffectCatalog.modules.flatMap { m -> [String] in
                ["## \(m.key)", EffectInfo.module(m.key)]
                    + m.types.map { "• \($0.name): \(EffectInfo.effect($0.name, module: m.key))" }
            }
        case .onDevice: [
            "Algumas funções ficam só na pedaleira e não aparecem no editor:",
            "## Afinador",
            "Pise nos dois footswitches ao mesmo tempo: solte em até 1 segundo depois de aparecer \"Bypass/Tuner\" (bypass) ou \"Mute/Tuner\" (mudo). O knob 2 escolhe cromático ou afinações (Open A, D, E, G, DADGAD); o knob 3 ativa drop tuning.",
            "## Looper",
            "Segure os dois footswitches até aparecer LOOPER. Grava frases curtas (cerca de 5 s no modo manual) com overdub. Enquanto o looper está ativo, o módulo DELAY fica desligado.",
            "## Ritmos",
            "A tecla RHYTHM ▶/■ toca padrões de bateria; knob 1 escolhe o padrão, knob 2 o tempo e knob 3 o volume. Com o ritmo ligado, o módulo REVERB fica desligado.",
            "## Menu GLOBAL (tecla USB/GLOBAL)",
            "Master level, tempo, afinação de referência, monitoração direta e nível de gravação USB, brilho do display, tipo de pilha e versão do firmware. Valem para todos os patches.",
            "## Outros",
            "• DIRECT: simulação de gabinete para fones e mesa de som.",
            "• PRE SELECT: ligue a pedaleira segurando o footswitch ▲ para escolher o próximo patch antes de trocar.",
            "• Footswitch FS01: pode ser configurado como bypass, troca de banco, ritmo, tap tempo ou funções de delay (tap, hold e mute).",
            "• Ligar segurando STORE/SWAP volta todos os patches de usuário ao padrão de fábrica (ALL INITIALIZE). Prefira o assistente do app (Arquivo › Voltar ao padrão de fábrica…), que guarda seus patches antes.",
        ]
        case .trouble: [
            "## O editor não encontra a pedaleira",
            "• Confira o cabo USB (use um cabo de dados, não só de carga) e se a pedaleira ligou.",
            "• Use o menu Pedaleira › Reconectar.",
            "• Se a pedaleira estiver em atualização de firmware ou standby, ela não responde. Mexa em qualquer controle para tirá-la do standby.",
            "## Sem som ou volume muito baixo",
            "• Confira o Patch Level e o Master Level (menu GLOBAL).",
            "• Com o pedal em VOLUME, veja se ele não está levantado.",
            "• Veja se a pedaleira não está no modo mudo (afinador).",
            "## O reverb ou o delay não funcionam",
            "Com o ritmo ligado o REVERB fica desligado; com o looper ativo, o DELAY fica desligado.",
            "## Muito ruído",
            "Ajuste o módulo ZNR (aumente o THRSH com cuidado), use a fonte original da Zoom e verifique os cabos.",
            "## Som distorcido demais",
            "Reduza o Gain e o Level do DRIVE. Se estiver no modo DIRECT, lembre que ele simula o gabinete.",
            "## A troca de patch não funciona",
            "A pedaleira pode estar no modo PRE SELECT. Desligue e ligue de novo.",
        ]
        }
    }
}

struct HelpView: View {
    @LocalState private var topic: HelpTopic? = .start

    var body: some View {
        NavigationSplitView {
            List(HelpTopic.allCases, selection: $topic) { t in
                Label(t.title, systemImage: t.icon).tag(t)
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 220)
        } detail: {
            ScrollView {
                HelpArticle(topic: topic ?? .start)
            }
        }
        .frame(minWidth: 720, minHeight: 520)
    }
}

struct HelpArticle: View {
    let topic: HelpTopic

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(topic.title, systemImage: topic.icon)
                .font(.largeTitle.weight(.semibold))
                .padding(.bottom, 4)
            ForEach(Array(topic.blocks.enumerated()), id: \.offset) { _, b in
                if b.hasPrefix("## ") {
                    Text(b.dropFirst(3)).font(.title3.weight(.semibold)).padding(.top, 8)
                } else if b.hasPrefix("• ") {
                    let item = b.dropFirst(2)
                    let numbered = item.first?.isNumber == true
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        if !numbered { Text("•").foregroundStyle(.secondary) }
                        Text(item)
                    }
                    .padding(.leading, numbered ? 4 : 0)
                } else {
                    Text(b).foregroundStyle(.primary)
                }
            }
            Text("Baseado no manual de operação da ZOOM G2Nu/G2.1Nu.")
                .font(.caption).foregroundStyle(.tertiary)
                .padding(.top, 16)
        }
        .textSelection(.enabled)
        .frame(maxWidth: 640, alignment: .leading)
        .padding(28)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
