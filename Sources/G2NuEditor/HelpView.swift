import G2NuKit
import SwiftUI

/// Conteúdo da ajuda, baseado no manual de operação da G2Nu/G2.1Nu
/// (Manual/G2Nu_G21Nu_0.pdf) e adaptado ao editor.
enum HelpTopic: String, CaseIterable, Identifiable {
    case start, concepts, screen, editing, saving, files, pedal, songPedal, effects, onDevice, trouble

    var id: String { rawValue }

    var title: String {
        switch self {
        case .start: L("Primeiros passos")
        case .concepts: L("Conceitos: patch, banco, módulo")
        case .screen: L("Conhecendo a tela")
        case .editing: L("Editando um som")
        case .saving: L("Gravando e revertendo")
        case .files: L("Backup, restauração e fábrica")
        case .pedal: L("Pedal de expressão")
        case .songPedal: L("Pedal da Música")
        case .effects: L("Módulos e efeitos")
        case .onDevice: L("Recursos da pedaleira")
        case .trouble: L("Solução de problemas")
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
    var blocks: [String] { Lang.isEnglish ? englishBlocks : portugueseBlocks }

    /// Texto original em português.
    private var portugueseBlocks: [String] {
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

    /// Versão em inglês, com a mesma estrutura de prefixos ("## ", "• ").
    private var englishBlocks: [String] {
        switch self {
        case .start: [
            "Welcome! This editor controls your Zoom G2Nu or G2.1Nu over a USB cable. Every change you make here happens on the pedal right away, so you can hear it while you tweak.",
            "## In 5 Steps",
            "• 1. Connect the pedal to your Mac with a USB cable. With the POWER switch off, the pedal runs on USB power; you can also use the AD-16 power adapter.",
            "• 2. Open the editor. It finds the pedal on its own and reads the 100 user patches (A0 to J9). The bar below the list shows the progress.",
            "• 3. Click a patch in the list: the pedal switches to it and its effect chain appears on the right.",
            "• 4. Play and tweak: turn modules on or off, change the effect type, and turn knobs by dragging up or down with the mouse.",
            "• 5. Like it? Use Store… (⌘S) to save it to the pedal's memory. If not, Revert throws the changes away.",
            "## Before You Start",
            "• Your original patches are saved automatically the first time you connect. To go back to them, use File › Restore Patches from Backup…",
            "• Turn down your amp before switching patches or changing Gain and Level, so you don't get any nasty surprises.",
            "• Using headphones or a mixing desk? Turn on DIRECT mode on the pedal (DIRECT key): it uses the cabinet simulation (CAB module).",
        ]
        case .concepts: [
            "## Patch",
            "A patch is a complete sound: which modules are on, the type of each effect and the position of every knob, plus the patch name and volume.",
            "## Banks",
            "Patches are grouped in banks of 10. The pedal has 10 user banks (A to J, patches A0 to J9) that you can edit and save, and 10 preset banks (00 to 99) that are read-only. The editor works with the user banks. Out of the box, they are identical to the presets.",
            "## Modules and the Chain",
            "Each module is like a separate pedal inside the G2Nu. The signal goes through them in this order: COMP → EFX → ZNR → DRIVE → EQ → (CAB) → MOD → DELAY → REVERB. Up to 8 modules can run at the same time.",
            "## Effect Type and Parameters",
            "Many modules offer different types: MOD, for example, can be a Chorus, Flanger, Delay and more. Parameters are the knobs of each type, and they change when you change the type.",
        ]
        case .screen: [
            "## Patch List (Left)",
            "• Shows the 100 user patches with the names stored on the pedal.",
            "• Click to switch patches. Use the search field to find a patch by name or number (e.g., \"D6\").",
            "• An orange dot means the current patch has changes that haven't been stored yet.",
            "## Header",
            "• The patch name (up to 8 characters) and the Patch Level knob, which sets the overall volume of the patch.",
            "• Revert throws the changes away; Store… saves them to the pedal.",
            "## Effect Chain",
            "• Each module appears as a pedal, in signal order. The menu above the pedal picks the effect type; the effect name is printed on the pedal.",
            "• Click the footswitch (the metal button at the bottom) or the switch in the card's corner to turn it on or off. The red LED lights up when the module is on.",
            "• On the EQ, drag each band's slider. CAB appears as a speaker cabinet and PEDAL as an expression pedal.",
            "• Click the ⓘ on a card to see what the effect does and what each knob is for.",
            "• Pedals that are off turn gray with the LED dark, but you can still adjust them.",
            "## Toolbar and Menus",
            "• ↻ Refresh reloads the patch from the pedal. The File menu has backup, export and import for patches. The Pedal menu has Reconnect and Reload Patch List.",
        ]
        case .editing: [
            "## Knobs",
            "• Drag up to increase and down to decrease. With VoiceOver, use the arrow keys. The value appears below the knob name.",
            "• Double-click to set it to the minimum.",
            "• Hover the pointer over a knob to see what it does.",
            "## Turning On, Off and Changing the Type",
            "• Each pedal's footswitch (or the switch at the top of the card) turns the module on and off, just like stepping on a pedal.",
            "• When you change the effect type, the pedal resets that module's knobs to the default values of the new type.",
            "## Name and Volume",
            "• Type the name and press Return. The pedal accepts unaccented letters, numbers, spaces and a few symbols (! # $ % & ' ( ) + , - . ; = @ [ ] ^ _ ` { } ~).",
            "• Patch Level sets the patch volume (2 to 100). To change the volume of all patches, use Master Level in the pedal's GLOBAL menu.",
            "## It Works Both Ways",
            "If you turn a knob on the pedal itself, the editor follows along. When you switch patches with the footswitches, the screen updates too.",
            "## \"♩ sync\" Values",
            "Some Time and Rate knobs go past their last numeric value into note values synced to the pedal's tempo (the BPM from the GLOBAL menu or the TAP key). The editor shows these values as \"♩ sync 1\", \"♩ sync 2\" and so on.",
        ]
        case .saving: [
            "Changes you make in the editor live in a draft (the pedal's \"edit buffer\"). If you switch patches without storing, they are lost, just like on the pedal itself.",
            "## Store",
            "• Click Store… (⌘S), choose the destination (A0–J9) and confirm.",
            "• Storing to a different number works like \"copy to\": the destination patch is replaced and the original stays where it was.",
            "• After storing, the editor reads the patch back from the pedal and confirms in the status bar (\"stored and verified\").",
            "## Revert",
            "Throws the changes away and reloads the patch as it is stored.",
            "## Careful",
            "Storing replaces the destination patch. Before every store, the app makes an automatic copy: to undo, use File › Restore Patches from Backup…",
        ]
        case .files: [
            "## Automatic Backups",
            "You don't have to remember to back up: the app makes copies on its own, in the app's Backups folder (File › Show Backups in Finder).",
            "• Originals: the first time the app reads the pedal, it saves all 100 patches as they were. This copy is never replaced.",
            "• Automatic: a copy on every connection, before every store, and before and after every restore, but only when something changed. The app keeps the 60 most recent.",
            "## Restoring Patches",
            "File › Restore Patches from Backup… shows the patches from the chosen backup next to the ones on the pedal. The ones that differ are already checked. Pick the ones you want back and confirm. Every stored patch is read back to verify it.",
            "• It works with the originals, the factory copy, any automatic copy, or an exported file (Other File… button).",
            "• Before restoring, the app saves the current state, so a restore can be undone too.",
            "## Restoring Factory Settings",
            "File › Restore Factory Settings… opens an assistant. The factory sounds live in the preset banks, which can't be read over USB. That's why the pedal itself does the restore (ALL INITIALIZE), and it replaces all patches A0–J9.",
            "• 1. The app saves a copy of your patches.",
            "• 2. You disconnect the pedal, hold STORE/SWAP, turn it back on and confirm with STORE/SWAP.",
            "• 3. The app notices the pedal is back, reads the factory patches and saves a copy of them.",
            "• 4. If you like, bring back some of your old patches.",
            "After that, the assistant also lets you return just some patches to their factory settings, without erasing the others.",
            "## Exporting and Opening Files",
            "• File › Export Backup of All 100 Patches… (⇧⌘E) saves a copy wherever you like, such as a USB flash drive or the cloud.",
            "• File › Export Current Patch… (⌘E) saves the sound you're editing, including your changes.",
            "• File › Open Patch… (⌘O) loads a patch from a file into the editor. It only goes into the pedal's memory when you use Store….",
        ]
        case .pedal: [
            "The PEDAL card sets what the expression pedal controls in this patch: the one built into the G2.1Nu, or an FP01/FP02 plugged into the G2Nu's CONTROL IN jack.",
            "## Targets",
            "• OFF: the pedal does nothing in this patch.",
            "• VOLUME: the pedal controls the volume. The volume never goes above what Master Level and Patch Level allow.",
            "• EFX, DRIVE, MOD, DELAY or REVERB: the pedal controls a parameter of the effect chosen in that module. For example, the frequency of PedalCry (wah) or the Bend of PDL Pitch.",
            "## Min and Max",
            "• Min is the value with the pedal all the way up; Max is the value with the pedal all the way down.",
            "• Min can be higher than Max: then the effect is at its maximum with the pedal raised.",
            "• On the G2.1Nu, pushing the pedal past the end of its travel turns the controlled module on and off (except for VOLUME).",
        ]
        case .songPedal: [
            "Song Pedal creates a tone from a YouTube video: the app listens to the song, builds an approximate patch for the G2Nu and draws a pedal inspired by the band. Everything happens on your Mac, with no internet use besides the video and at no cost.",
            "## How to Use It",
            "• Click Song Pedal in the toolbar (or Pedal › Create Pedal from a Song…, ⇧⌘M).",
            "• Paste the video link and click Load. Check the band or artist name: the app suggests one based on the title.",
            "• Click Listen and Create Pedal. The video plays in YouTube's official player and the app listens for 45 seconds (only while it's playing). Pick a section where the guitar stands out. You can stop early with That's Enough.",
            "• The pedal appears right away. Click its footswitch (or Hear on Pedal) to load the tone on the G2Nu.",
            "• Like it? Click Store… on the pedal's card (or Store to a Patch… right after creating it). Choose the name to show on the display (up to 8 letters) and the destination patch: the same A0–J9 as in the list on the left. Whatever was in that patch is replaced, but the app saves a copy first (File › Restore Patches from Backup… undoes it).",
            "• After storing, the patch is selected on the pedal and the card shows where the pedal is stored (e.g., \"Stored in patch B3\"). If you turn the pedal's knobs later, it lets you know there are changes that haven't been stored.",
            "• Just listening doesn't store anything: the pedal's footswitch loads the tone on the G2Nu temporarily; when you switch patches, it's gone.",
            "## How the Tone Is Built",
            "• Style: the app has a table of hundreds of bands and artists, from Brazil and around the world, each linked to a style (metal, hard rock, grunge, blues, funk, reggae, MPB…). Each style has a base tone: the typical amp type, gain, EQ, modulation, delay and reverb.",
            "• Band not in the table: the app looks for clues in the video title (\"acoustic\", \"blues\", \"metal\"…) and, if it finds none, works out the style from the sound of the video.",
            "• Audio: gain follows how saturated the sound is; Tone follows its brightness; the EQ picks up part of the bass/treble balance; the delay is set to the song's tempo (BPM); reverb and delay grow with the measured ambience; a wide stereo image on a clean sound turns on a chorus.",
            "• The measurements come from the whole mix, drums and vocals included, so they count for less when the band is a known one.",
            "• Use Create Without Listening when you don't want to grant audio permission: the tone then comes from the style alone.",
            "## The Song Pedals Area",
            "• It's below the effect chain, in the main window. Each pedal has three knobs picked for its style; turning them changes the saved tone (and the pedal, if that tone is loaded).",
            "• The ⓘ explains the tone: the effect chain, the reasons behind each choice and tips on how to play.",
            "• The lit LED shows which pedal is loaded right now. It goes dark when you switch patches.",
            "## The Pedal's Look",
            "• The colors come from the video thumbnail (the most vivid one becomes the body; the most different one, the details). Font, finish and graphics match the mood of the style. The name comes from the song title.",
            "• No logos or trademarks: it's an original pedal inspired by the band.",
            "## Permission and Privacy",
            "• The first time it listens, macOS asks to let the app capture system audio. If you deny it by mistake, allow it in System Settings › Privacy & Security › Screen & System Audio Recording.",
            "• The audio is analyzed in memory and then discarded: nothing is recorded or sent anywhere.",
            "• Silence other sounds (other videos, notifications) while it listens: the app hears everything your Mac plays.",
            "## Limitations",
            "• It's an approximation: the guitar, pickups, amp and mix of the recording change the sound a lot, and the app knows styles, not the exact gear used on each song. Use the pedal as a starting point and fine-tune by ear.",
        ]
        case .effects:
            // Montado a partir de EffectInfo, que já devolve o texto no idioma em uso.
            portugueseBlocks
        case .onDevice: [
            "Some features live only on the pedal and don't appear in the editor:",
            "## Tuner",
            "Press both footswitches at the same time: release within 1 second after \"Bypass/Tuner\" (bypass) or \"Mute/Tuner\" (mute) appears. Knob 2 chooses chromatic or alternate tunings (Open A, D, E, G, DADGAD); knob 3 turns on drop tuning.",
            "## Looper",
            "Hold both footswitches until LOOPER appears. It records short phrases (about 5 s in manual mode) with overdub. While the looper is on, the DELAY module is turned off.",
            "## Rhythms",
            "The RHYTHM ▶/■ key plays drum patterns; knob 1 picks the pattern, knob 2 the tempo and knob 3 the volume. While a rhythm is on, the REVERB module is turned off.",
            "## GLOBAL Menu (USB/GLOBAL Key)",
            "Master level, tempo, reference pitch, direct monitoring and USB recording level, display brightness, battery type and firmware version. These apply to all patches.",
            "## Other",
            "• DIRECT: cabinet simulation for headphones and mixing desks.",
            "• PRE SELECT: turn the pedal on while holding the ▲ footswitch to choose the next patch before switching to it.",
            "• FS01 footswitch: can be set up for bypass, bank change, rhythm, tap tempo or delay functions (tap, hold and mute).",
            "• Turning the pedal on while holding STORE/SWAP returns all user patches to their factory settings (ALL INITIALIZE). The app's assistant (File › Restore Factory Settings…) is a better choice, since it saves your patches first.",
        ]
        case .trouble: [
            "## The Editor Can't Find the Pedal",
            "• Check the USB cable (use a data cable, not a charge-only one) and make sure the pedal is on.",
            "• Use the Pedal › Reconnect menu.",
            "• If the pedal is updating its firmware or is in standby, it won't respond. Touch any control to wake it from standby.",
            "## No Sound or Very Low Volume",
            "• Check Patch Level and Master Level (GLOBAL menu).",
            "• If the pedal is set to VOLUME, make sure it isn't raised.",
            "• Make sure the pedal isn't in mute mode (tuner).",
            "## Reverb or Delay Doesn't Work",
            "With a rhythm on, REVERB is turned off; with the looper on, DELAY is turned off.",
            "## Too Much Noise",
            "Adjust the ZNR module (raise THRSH carefully), use Zoom's original power adapter and check your cables.",
            "## Too Much Distortion",
            "Lower the DRIVE's Gain and Level. If you're in DIRECT mode, remember it simulates the cabinet.",
            "## Switching Patches Doesn't Work",
            "The pedal may be in PRE SELECT mode. Turn it off and on again.",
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
            Text(L("Baseado no manual de operação da ZOOM G2Nu/G2.1Nu."))
                .font(.caption).foregroundStyle(.tertiary)
                .padding(.top, 16)
        }
        .textSelection(.enabled)
        .frame(maxWidth: 640, alignment: .leading)
        .padding(28)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
