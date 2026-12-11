import G2NuKit

/// Textos de ajuda sobre módulos, efeitos e parâmetros, baseados no manual
/// de operação da G2Nu/G2.1Nu (Manual/G2Nu_G21Nu_0.pdf, págs. 33–48).
/// Nomes de marcas aparecem só para indicar o timbre de referência.
enum EffectInfo {
    static func module(_ key: String) -> String {
        switch key {
        case "COMP": "Compressor: reduz os picos e realça as notas fracas, deixando o volume mais uniforme e aumentando a sustentação."
        case "EFX": "Efeitos especiais e filtros: wahs, auto-wah, booster, tremolo, modulador em anel, ataque lento e oitavador."
        case "ZNR": "Redução de ruído: corta o chiado e a microfonia quando você não está tocando."
        case "DRIVE": "O coração do timbre: 29 simulações de amplificadores e pedais de distorção, do clean ao high gain, mais um simulador de violão."
        case "EQ": "Equalizador de 6 bandas (160 Hz a 12 kHz), cada uma com ±12 dB. Na pedaleira aparece dividido em EQ Lo e EQ Hi."
        case "CAB": "Simulação de gabinete usada no modo DIRECT (fones ou mesa de som). MATCHED escolhe o gabinete que combina com o DRIVE."
        case "MOD": "Modulação e ambiência: chorus, flanger, phaser, vibrato, pitch shifters, além de delays curtos."
        case "DELAY": "Delays longos (até 5 s): normal, eco de fita, analógico, ping-pong e reverso."
        case "REVERB": "Reverberação (sala, salão, mola, arena…), reflexões iniciais e delay multi-tap."
        default: ""
        }
    }

    static func effect(_ name: String, module: String = "") -> String {
        if module == "DELAY", name == "Delay" { return "Delay longo e limpo, até 5000 ms. Aceita as funções de footswitch DL TAP, HOLD e MUTE." }
        return types[name] ?? ""
    }

    private static let types: [String: String] = [
        // COMP
        "COMP": "Compressor no estilo do MXR Dyna Comp. Simples: sensibilidade, ataque e nível.",
        "RackComp": "Compressor de rack, com ajuste mais detalhado de limiar e taxa de compressão.",
        "M Comp": "Compressor de resposta mais natural, bom para limpos e dedilhados.",
        // EFX
        "AutoWah": "Wah que abre e fecha de acordo com a força da palhetada.",
        "Resonance": "Filtro ressonante que varia com a intensidade da palhetada.",
        "Booster": "Aumenta o ganho do sinal para deixar o som mais encorpado ou empurrar o DRIVE.",
        "Tremolo": "Varia o volume em ritmo constante. A forma de onda define o caráter da pulsação.",
        "RingMod": "Modulador em anel: som metálico e sineiro. A frequência muda tudo.",
        "SlowATTCK": "Suaviza o ataque de cada nota, como um violino ou um volume pedal automático.",
        "Octave": "Acrescenta uma nota uma oitava abaixo da original.",
        "PedalVx": "Wah vintage no estilo Vox. Sem pedal de expressão, soa como um wah parado no meio.",
        "PedalCry": "Wah vintage no estilo Crybaby. Ideal com pedal de expressão.",
        // ZNR
        "ZNR": "Redução de ruído da Zoom: corta ruído nas pausas sem alterar o timbre.",
        "NoiseGate": "Noise gate: silencia o som nas pausas.",
        "DirtyGate": "Gate de estilo vintage, com fechamento característico.",
        // DRIVE
        "FD Combo": "Clean e crunch de um Fender Twin Reverb ’65.",
        "VX Combo": "Vox AC30 em classe A: brilho e crunch britânico.",
        "US Blues": "Crunch de um Fender Tweed Bassman, ótimo para blues.",
        "BG Crunch": "Crunch de um combo Mesa Boogie MkIII.",
        "HW Stack": "Hiwatt Custom 100: potente e definido.",
        "MS Crunch": "Crunch do Marshall 1959 (plexi), som clássico de rock.",
        "MS Drive": "High gain de um Marshall JCM2000.",
        "PV Drive": "High gain do Peavey 5150.",
        "DZ Drive": "High gain do alemão Diezel Herbert.",
        "BG Drive": "Canal vermelho do Mesa Boogie Dual Rectifier: metal moderno.",
        "OverDrive": "Overdrive clássico no estilo Boss OD-1.",
        "T Scream": "Tube Screamer (Ibanez TS808): overdrive médio, ótimo como booster.",
        "Governor": "Distorção no estilo Marshall Guv’nor.",
        "Dist +": "Distorção no estilo MXR Distortion+.",
        "Dist 1": "Distorção no estilo Boss DS-1.",
        "Squeak": "Distorção rasgada no estilo Pro Co Rat.",
        "FuzzSmile": "Fuzz no estilo Fuzz Face: fuzz clássico dos anos 60.",
        "GreatMuff": "Fuzz gordo e doce no estilo Big Muff.",
        "MetalWRLD": "Distorção de metal no estilo Boss Metal Zone: muita sustentação e médios graves.",
        "HotBox": "Pré-amplificador valvulado no estilo Matchless Hotbox.",
        "Z Clean": "Clean original da Zoom, limpo e sem coloração.",
        "Z Wild": "High gain com ainda mais saturação.",
        "Z MP1": "Mistura de ADA MP1 com Marshall JCM800.",
        "Z Bottom": "High gain com ênfase em graves e médios.",
        "Z Dream": "Lead high gain inspirado no Mesa Boogie Road King.",
        "Z Scream": "High gain equilibrado do grave ao agudo.",
        "Z Neos": "Crunch de um Vox AC30 modificado.",
        "Lead": "Distorção brilhante e suave para solos.",
        "ExtremeDS": "Distorção de ganho extremo.",
        "Aco.Sim": "Faz a guitarra elétrica soar como violão.",
        // EQ
        "Equalizer": "Seis bandas: 160 Hz, 400 Hz, 800 Hz, 3,2 kHz, 6,4 kHz e 12 kHz.",
        // CAB
        "MATCHED": "Escolhe automaticamente o gabinete adequado ao tipo de DRIVE.",
        "COMBO": "Combo 2×12 no estilo Fender.",
        "TWEED": "Gabinete tweed 4×10 no estilo Fender.",
        "STACK": "Caixa 4×12 no estilo Marshall.",
        // MOD
        "Chorus": "Mistura uma cópia levemente desafinada e oscilante para dar movimento e corpo.",
        "VintageCE": "Chorus vintage no estilo Boss CE-1.",
        "StereoCho": "Chorus estéreo de timbre limpo.",
        "Ensemble": "Chorus em conjunto, com movimento tridimensional.",
        "Phaser": "Varredura de fase; Color escolhe 4 ou 8 estágios (normal ou invertido).",
        "Flanger": "Ondulação forte, som de \"avião a jato\".",
        "DynaFLNGR": "Flanger cujo volume varia com a intensidade do que você toca.",
        "Vibrato": "Vibrato automático na afinação.",
        "Step": "Efeito em degraus, quebrando o som em passos.",
        "Cry": "Som de \"guitarra falante\", como um talk box.",
        "Detune": "Cópia levemente desafinada: chorus sem a sensação de modulação.",
        "PitchSHFT": "Muda a afinação para cima ou para baixo, em semitons.",
        "MonoPitch": "Pitch shifter para notas isoladas, com menos artefatos.",
        "HPS": "Harmonizador inteligente: adiciona terças, quintas etc. dentro da escala e tom escolhidos.",
        "PDL Pitch": "Pitch controlado pelo pedal de expressão (efeito whammy).",
        "CombFLTR": "Filtro pente: um flanger \"congelado\", funciona como um EQ especial.",
        "Air": "Ambiência de sala para dar profundidade.",
        "Delay": "Delay de até 2000 ms dentro do módulo de modulação.",
        "TapeEcho": "Eco de fita; mudar o tempo altera a afinação das repetições.",
        "ModDelay": "Delay com modulação nas repetições.",
        "DynaDelay": "Delay cujo volume das repetições reage à intensidade do que você toca.",
        // DELAY
        "Echo": "Eco de fita longo, até 5000 ms.",
        "AnalogDLY": "Delay analógico, repetições mais escuras, até 5000 ms.",
        "PingPongD": "Repetições alternando entre esquerda e direita.",
        "ReverseDL": "Delay reverso (repetições de trás para frente), até 2500 ms.",
        // REVERB
        "Hall": "Acústica de uma sala de concerto.",
        "Room": "Acústica de um quarto ou sala pequena.",
        "Spring": "Reverb de mola, como nos amplificadores clássicos.",
        "Arena": "Ambiente enorme, como um ginásio.",
        "TiledRoom": "Sala azulejada, reflexões brilhantes.",
        "EarlyRef": "Só as primeiras reflexões; Shape vai de reverso a gate e decay.",
        "MultiTapD": "Várias repetições com tempos diferentes; o padrão vai do rítmico ao aleatório.",
    ]

    static func parameter(_ name: String, module: String, effect: String) -> String {
        switch name {
        case "Gain": return "Quantidade de distorção."
        case "Tone": return "Timbre: mais escuro para a esquerda, mais brilhante para a direita."
        case "Level": return "Volume do sinal na saída deste módulo."
        case "Mix": return "Quanto do som do efeito é misturado ao som original."
        case "Bal": return "Equilíbrio entre o som original e o do efeito."
        case "F.B": return "Realimentação: quanto mais alto, mais repetições."
        case "Time":
            return module == "COMP" || effect == "SlowATTCK"
                ? "Tempo de ataque."
                : "Tempo do delay. Acima do máximo em ms, os valores \"♩ sinc\" seguem o tempo (BPM) da pedaleira."
        case "Rate": return "Velocidade da modulação. Valores \"♩ sinc\" seguem o tempo (BPM) da pedaleira."
        case "Depth": return "Intensidade da modulação."
        case "Reso": return "Ressonância: realça a frequência do efeito."
        case "Sense": return "Sensibilidade à força da palhetada. Valores negativos invertem o movimento."
        case "THRSH": return module == "ZNR"
            ? "Limiar: suba até onde o som não seja cortado de forma estranha."
            : "Nível a partir do qual o efeito começa a agir."
        case "Ratio": return "Taxa de compressão: quanto maior, mais o volume é achatado."
        case "ATTCK": return "Velocidade com que o compressor reage (lenta ou rápida)."
        case "Range": return "Faixa de frequências processada."
        case "Wave": return "Forma de onda: UP (subida), DWN (descida), TRI (triangular). Números maiores = efeito mais marcado."
        case "Freq": return "Frequência realçada ou de modulação."
        case "Curve": return "Curva da subida de volume no ataque."
        case "OctLV": return "Volume da oitava abaixo."
        case "DryLV": return "Volume do som original."
        case "DryMX": return "Mistura com o som original."
        case "Top": return "Brilho das cordas do violão simulado."
        case "Body": return "Ressonância do corpo do violão simulado."
        case "Comp": return "Sensibilidade do compressor interno."
        case "Color": return effect == "Phaser" ? "Tipo: 4 ou 8 estágios, normal ou invertido." : "Tipo de variação de afinação controlada pelo pedal."
        case "Cent": return "Desafinação em cents (1/100 de semitom)."
        case "PreD": return "Pré-delay do som do efeito."
        case "Shift": return "Transposição em semitons; \"dt\" dá um leve desafinado."
        case "Scale": return "Intervalo adicionado (ex.: 3 = terça acima, −3 = terça abaixo)."
        case "Key": return "Tônica (tom) da escala usada pelo harmonizador."
        case "Bend": return "Quanto o pitch muda com o pedal."
        case "Size": return "Tamanho do ambiente."
        case "Decay": return "Duração da reverberação."
        case "Shape": return "Envelope: negativo = reverso, 0 = gate, positivo = decay."
        case "PTTRN": return "Padrão das repetições do multi-tap."
        default:
            if name.hasSuffix("Hz") { return "Corta ou reforça a banda de \(name) (±12 dB)." }
            return ""
        }
    }
}
