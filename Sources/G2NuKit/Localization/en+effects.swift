// Traduções português → inglês (effects). Chave = texto exato usado em L("…").

extension EnglishStrings {
    static let effects: [String: String] = [
        // EffectInfo.module
        "Compressor: reduz os picos e realça as notas fracas, deixando o volume mais uniforme e aumentando a sustentação.":
            "Compressor: tames peaks and brings up quiet notes, evening out the volume and adding sustain.",
        "Efeitos especiais e filtros: wahs, auto-wah, booster, tremolo, modulador em anel, ataque lento e oitavador.":
            "Special effects and filters: wahs, auto-wah, booster, tremolo, ring modulator, slow attack and octave.",
        "Redução de ruído: corta o chiado e a microfonia quando você não está tocando.":
            "Noise reduction: cuts hiss and feedback when you’re not playing.",
        "O coração do timbre: 29 simulações de amplificadores e pedais de distorção, do clean ao high gain, mais um simulador de violão.":
            "The heart of your tone: 29 amp and distortion-pedal models, from clean to high gain, plus an acoustic guitar simulator.",
        "Equalizador de 6 bandas (160 Hz a 12 kHz), cada uma com ±12 dB. Na pedaleira aparece dividido em EQ Lo e EQ Hi.":
            "6-band equalizer (160 Hz to 12 kHz), ±12 dB per band. On the pedal it’s split into EQ Lo and EQ Hi.",
        "Simulação de gabinete usada no modo DIRECT (fones ou mesa de som). MATCHED escolhe o gabinete que combina com o DRIVE.":
            "Cabinet simulation used in DIRECT mode (headphones or mixing console). MATCHED picks the cabinet that suits the DRIVE.",
        "Modulação e ambiência: chorus, flanger, phaser, vibrato, pitch shifters, além de delays curtos.":
            "Modulation and ambience: chorus, flanger, phaser, vibrato, pitch shifters, plus short delays.",
        "Delays longos (até 5 s): normal, eco de fita, analógico, ping-pong e reverso.":
            "Long delays (up to 5 s): normal, tape echo, analog, ping-pong and reverse.",
        "Reverberação (sala, salão, mola, arena…), reflexões iniciais e delay multi-tap.":
            "Reverb (room, hall, spring, arena…), early reflections and multi-tap delay.",

        // EffectInfo.effect (DELAY › Delay)
        "Delay longo e limpo, até 5000 ms. Aceita as funções de footswitch DL TAP, HOLD e MUTE.":
            "Long, clean delay, up to 5000 ms. Supports the DL TAP, HOLD and MUTE footswitch functions.",

        // EffectInfo.parameter
        "Quantidade de distorção.": "Amount of distortion.",
        "Timbre: mais escuro para a esquerda, mais brilhante para a direita.": "Tone: darker to the left, brighter to the right.",
        "Volume do sinal na saída deste módulo.": "Signal level at this module’s output.",
        "Quanto do som do efeito é misturado ao som original.": "How much of the effect sound is mixed with the original sound.",
        "Equilíbrio entre o som original e o do efeito.": "Balance between the original sound and the effect.",
        "Realimentação: quanto mais alto, mais repetições.": "Feedback: the higher it is, the more repeats.",
        "Tempo de ataque.": "Attack time.",
        "Tempo do delay. Acima do máximo em ms, os valores \"♩ sinc\" seguem o tempo (BPM) da pedaleira.":
            "Delay time. Past the maximum in ms, the \"♩ sync\" values follow the pedal’s tempo (BPM).",
        "Velocidade da modulação. Valores \"♩ sinc\" seguem o tempo (BPM) da pedaleira.":
            "Modulation speed. \"♩ sync\" values follow the pedal’s tempo (BPM).",
        "Intensidade da modulação.": "Modulation intensity.",
        "Ressonância: realça a frequência do efeito.": "Resonance: emphasizes the effect’s frequency.",
        "Sensibilidade à força da palhetada. Valores negativos invertem o movimento.":
            "Sensitivity to picking strength. Negative values reverse the movement.",
        "Limiar: suba até onde o som não seja cortado de forma estranha.":
            "Threshold: raise it as far as you can without the sound getting cut off unnaturally.",
        "Nível a partir do qual o efeito começa a agir.": "Level at which the effect starts to kick in.",
        "Taxa de compressão: quanto maior, mais o volume é achatado.": "Compression ratio: the higher it is, the more the volume is flattened.",
        "Velocidade com que o compressor reage (lenta ou rápida).": "How quickly the compressor reacts (slow or fast).",
        "Faixa de frequências processada.": "Frequency range being processed.",
        "Forma de onda: UP (subida), DWN (descida), TRI (triangular). Números maiores = efeito mais marcado.":
            "Waveform: UP (rising), DWN (falling), TRI (triangle). Higher numbers = a stronger effect.",
        "Frequência realçada ou de modulação.": "Emphasized or modulation frequency.",
        "Curva da subida de volume no ataque.": "Curve of the volume swell on the attack.",
        "Volume da oitava abaixo.": "Level of the octave below.",
        "Volume do som original.": "Level of the original sound.",
        "Mistura com o som original.": "Mix with the original sound.",
        "Brilho das cordas do violão simulado.": "String brightness of the simulated acoustic.",
        "Ressonância do corpo do violão simulado.": "Body resonance of the simulated acoustic.",
        "Sensibilidade do compressor interno.": "Sensitivity of the built-in compressor.",
        "Tipo: 4 ou 8 estágios, normal ou invertido.": "Type: 4 or 8 stages, normal or inverted.",
        "Tipo de variação de afinação controlada pelo pedal.": "Type of pitch change controlled by the pedal.",
        "Desafinação em cents (1/100 de semitom).": "Detune in cents (1/100 of a semitone).",
        "Pré-delay do som do efeito.": "Pre-delay of the effect sound.",
        "Transposição em semitons; \"dt\" dá um leve desafinado.": "Transposition in semitones; \"dt\" adds a slight detune.",
        "Intervalo adicionado (ex.: 3 = terça acima, −3 = terça abaixo).": "Added interval (e.g., 3 = a third above, −3 = a third below).",
        "Tônica (tom) da escala usada pelo harmonizador.": "Root note (key) of the scale used by the harmonizer.",
        "Quanto o pitch muda com o pedal.": "How much the pitch changes with the pedal.",
        "Tamanho do ambiente.": "Size of the space.",
        "Duração da reverberação.": "Length of the reverb.",
        "Envelope: negativo = reverso, 0 = gate, positivo = decay.": "Envelope: negative = reverse, 0 = gate, positive = decay.",
        "Padrão das repetições do multi-tap.": "Pattern of the multi-tap repeats.",
        "Corta ou reforça a banda de %@ (±12 dB).": "Cuts or boosts the %@ band (±12 dB).",
    ]
}
