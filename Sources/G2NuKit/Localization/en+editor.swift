// Traduções português → inglês (editor). Chave = texto exato usado em L("…").

extension EnglishStrings {
    static let editor: [String: String] = [
        // ModuleCard.swift
        "O que faz %@?": "What does %@ do?",
        "Ligado": "On",
        "Desligar %@": "Turn off %@",
        "Ligar %@": "Turn on %@",
        "Tipo": "Type",
        "Usado no modo DIRECT da pedaleira": "Used in the pedal's DIRECT mode",
        "O que faz o pedal de expressão?": "What does the expression pedal do?",
        "O pedal de expressão (embutido na G2.1Nu, ou FP01/FP02 na entrada CONTROL IN da G2Nu) controla o volume ou um parâmetro do efeito escolhido.\n\nMín é o valor com o pedal para cima e Máx com o pedal para baixo. Se Mín for maior que Máx, o efeito fica invertido.":
            "The expression pedal (built into the G2.1Nu, or an FP01/FP02 plugged into the G2Nu's CONTROL IN jack) controls the volume or a parameter of the selected effect.\n\nMin is the value with the pedal up, and Max with the pedal down. If Min is greater than Max, the effect is reversed.",
        "Controla": "Controls",
        "Mín = pedal para cima, Máx = pedal para baixo.": "Min = pedal up, Max = pedal down.",
        "Mín": "Min",
        "Máx": "Max",
        "Escolha o que o pedal controla": "Choose what the pedal controls",

        // KnobView.swift
        "Arraste para cima/baixo para ajustar; clique duas vezes para o mínimo.": "Drag up/down to adjust; double-click to set the minimum.",

        // Stompbox.swift
        "Clique para desligar %@ (como pisar no pedal)": "Click to turn off %@ (like stepping on the pedal)",
        "Clique para ligar %@ (como pisar no pedal)": "Click to turn on %@ (like stepping on the pedal)",
        "SEM AJUSTES": "NO CONTROLS",
        "Desligado": "Off",
        "Footswitch: liga e desliga o módulo": "Footswitch: turns the module on and off",
        "Arraste para ajustar; clique duas vezes para 0 dB.": "Drag to adjust; double-click to set 0 dB.",

        // Onboarding.swift — dicas
        "Arraste um knob para cima ou para baixo para mudar o valor. Clique duas vezes para levá-lo ao mínimo.":
            "Drag a knob up or down to change its value. Double-click to send it to the minimum.",
        "Clique no footswitch (o botão de metal) do pedal para ligar ou desligar o módulo, como se pisasse nele. A chave no canto do cartão faz o mesmo.":
            "Click a pedal's footswitch (the metal button) to turn the module on or off, just like stepping on it. The switch in the card's corner does the same.",
        "Não sabe o que um efeito faz? Clique no ⓘ do cartão para ver a explicação do efeito e de cada knob.":
            "Not sure what an effect does? Click the ⓘ on its card for an explanation of the effect and each knob.",
        "Clique num patch da lista para a pedaleira trocar para ele. A busca aceita nome ou número (ex.: D6).":
            "Click a patch in the list and the pedal switches to it. Search works with a name or a number (e.g., D6).",
        "As mudanças ficam num rascunho até você gravar. Trocar de patch sem gravar descarta tudo — use Reverter para desfazer.":
            "Changes stay in the edit buffer until you store them. Switching patches without storing discards everything — use Revert to undo.",
        "Gravar… (⌘S) salva o som na pedaleira. Gravar em outro número funciona como \"copiar para\".":
            "Store… (⌘S) saves the sound to the pedal. Storing to a different number works like \"copy to\".",
        "O app guarda seus patches originais e uma cópia antes de cada gravação. Para voltar atrás: Arquivo › Restaurar patches de um backup…":
            "The app keeps your original patches and makes a copy before every store. To go back: File › Restore Patches from Backup…",
        "Quer recomeçar do zero? Arquivo › Voltar ao padrão de fábrica… guia a restauração e guarda seus patches antes.":
            "Want to start over from scratch? File › Restore Factory Settings… walks you through it and saves your patches first.",
        "Comece pelo DRIVE: escolha o tipo de amplificador e acerte Gain, Tone e Level. Depois ajuste o EQ e só então os efeitos.":
            "Start with DRIVE: pick the amp type and set Gain, Tone and Level. Then adjust the EQ, and only then the effects.",
        "Muito ruído com distorção alta? Ligue o ZNR e suba o THRSH até onde as notas não sejam cortadas.":
            "Too much noise with high gain? Turn on ZNR and raise THRSH as far as you can without cutting off notes.",
        "Valores \"♩ sinc\" em Time e Rate seguem o tempo (BPM) da pedaleira, definido no menu GLOBAL ou na tecla TAP.":
            "\"♩ sync\" values in Time and Rate follow the pedal's tempo (BPM), set in the GLOBAL menu or with the TAP key.",
        "O cartão PEDAL escolhe o que o pedal de expressão controla: volume, wah, pitch etc.":
            "The PEDAL card chooses what the expression pedal controls: volume, wah, pitch, and more.",
        "Tocando com fones ou na mesa de som? Ative o modo DIRECT na pedaleira para usar a simulação de gabinete (CAB).":
            "Playing through headphones or a mixing board? Turn on DIRECT mode on the pedal to use the cabinet simulation (CAB).",

        // Onboarding.swift — faixa de dicas
        "Dica %ld de %ld": "Tip %ld of %ld",
        "Dica anterior": "Previous tip",
        "Próxima dica": "Next tip",
        "Ajuda": "Help",
        "Ocultar dicas (reative em Ajuda › Mostrar dicas)": "Hide tips (turn them back on in Help › Show Tips)",

        // Onboarding.swift — boas-vindas
        "Conecte": "Connect",
        "Ligue a G2Nu/G2.1Nu ao Mac pelo cabo USB. O editor encontra a pedaleira sozinho e lê os 100 patches de usuário (A0–J9).":
            "Connect the G2Nu/G2.1Nu to your Mac with a USB cable. The editor finds the pedal on its own and reads the 100 user patches (A0–J9).",
        "Escolha um patch": "Pick a patch",
        "Clique num patch na lista à esquerda; a pedaleira troca para ele na hora.":
            "Click a patch in the list on the left; the pedal switches to it right away.",
        "Ajuste ouvindo": "Tweak by ear",
        "Ligue e desligue módulos, troque o tipo de efeito e arraste os knobs. Tudo soa na pedaleira em tempo real.":
            "Turn modules on and off, change effect types and drag the knobs. You hear everything on the pedal in real time.",
        "Grave": "Store",
        "Gostou? Gravar… (⌘S) salva na pedaleira. Não gostou? Reverter descarta as mudanças.":
            "Like it? Store… (⌘S) saves it to the pedal. Don't like it? Revert discards your changes.",
        "Sem medo de errar": "No fear of mistakes",
        "Bem-vindo ao G2Nu Editor": "Welcome to G2Nu Editor",
        "Crie e ajuste os sons da sua pedaleira pelo Mac, em cinco passos:": "Create and tweak your pedal's sounds from your Mac in five steps:",
        "Abrir a ajuda completa": "Open Full Help",
        "Começar": "Get Started",
    ]
}
