import Foundation

/// Estilos musicais que o gerador local conhece. Cada um traz um timbre-base
/// (o "jeito" típico da guitarra no gênero) e uma identidade visual.
public enum Genre: String, CaseIterable, Codable, Sendable {
    case metal, hardRock, classicRock, punk, grunge, alternative, atmospheric
    case psychedelic, blues, funk, pop, jazz, country, surf, reggae, acoustic

    public var label: String {
        switch self {
        case .metal: "metal"
        case .hardRock: "hard rock"
        case .classicRock: L("rock clássico")
        case .punk: "punk"
        case .grunge: "grunge"
        case .alternative: L("rock alternativo")
        case .atmospheric: L("rock atmosférico")
        case .psychedelic: L("psicodélico")
        case .blues: "blues"
        case .funk: "funk"
        case .pop: "pop"
        case .jazz: "jazz"
        case .country: "country"
        case .surf: "surf music"
        case .reggae: "reggae"
        case .acoustic: L("acústico / MPB")
        }
    }
}

/// Monta um timbre da G2Nu e um pedal só com regras locais: estilo da banda
/// (tabela embutida), medições do áudio e cores da capa do vídeo. Sem internet.
public enum LocalToneDesigner {

    // MARK: - Entrada principal

    public static func design(band: String, videoTitle: String?, features: AudioFeatures?, palette: [String]) -> ToneDesign {
        let song = songTitle(from: videoTitle, band: band)
        let known = genre(forBand: band)
        let hinted = genre(fromText: (videoTitle ?? "") + " " + band)
        let fromAudio = features.map(genre(from:))
        let genre = known ?? hinted ?? fromAudio ?? .classicRock
        var p = profile(genre)
        let seed = stableHash(band.lowercased() + song.lowercased())
        let live = isLive(videoTitle)

        // Quanto confiar no áudio: mais quando a banda não é conhecida.
        let audioWeight = known != nil ? 0.3 : 0.7

        // Ganho: saturação estimada pela planicidade espectral e pela crista.
        if let f = features, p.driveType != "Aco.Sim" {
            let dist = clamp((f.flatness - 0.12) / 0.3, 0, 1) * 0.6 + clamp((14 - f.crestDB) / 8, 0, 1) * 0.4
            let audioGain = 8 + dist * 85
            p.gain = Int((Double(p.gain) * (1 - audioWeight) + audioGain * audioWeight).rounded())
        }
        // Brilho: centroide espectral mexe no Tone do drive e do reverb.
        var brightness = 0.0
        if let f = features {
            brightness = clamp((f.centroidHz - 1800) / 1200, -1, 1)
            p.tone = Int(clamp(Double(p.tone) + brightness * 5, 2, 28).rounded())
        }
        // EQ: curva do estilo + uma parte do equilíbrio medido (comparado a uma mix típica).
        var eq = p.eq
        if let f = features, f.bands.count == 6 {
            let typicalMix: [Double] = [4, 2, 0, -1, -3, -6]
            for i in 0..<6 {
                let dev = f.bands[i].relativeDB - typicalMix[i]
                eq[i] = Int(clamp(Double(eq[i]) + clamp(dev * 0.35, -4, 4), -12, 12).rounded())
            }
        }
        // Ambiência: o decaimento depois dos ataques regula reverb (e delay).
        var ambience = 0.5
        if let d = features?.decayDBPerSecond { ambience = clamp((60 + d) / 40, 0, 1) }
        if live { ambience = max(ambience, 0.65) }
        let reverbMix = Int(clamp(Double(p.reverbMix) * (0.5 + ambience), 0, 70).rounded())
        let reverbDecay = Int(clamp(Double(p.reverbDecay) * (0.6 + ambience * 0.8), 1, 30).rounded())
        let reverbTone = Int(clamp(5 + brightness * 2, 1, 9).rounded())

        // Delay no tempo da música.
        let bpm = features.flatMap { $0.bpmConfidence > 0.15 ? $0.bpm : nil }
        var delayMs: Int?
        var delayNote = ""
        if let d = p.delay {
            if let fixed = d.fixedMs {
                delayMs = fixed
                delayNote = L("slapback curto (%ld ms)", fixed)
            } else if let bpm {
                delayMs = Int(clamp(60000 / bpm * d.subdivision, 60, 2000).rounded())
                delayNote = L("%@ a %ld BPM (%ld ms)", subdivisionName(d.subdivision), Int(bpm.rounded()), delayMs!)
            } else {
                delayMs = d.defaultMs
                delayNote = L("%ld ms (andamento não medido)", d.defaultMs)
            }
        }
        // Estéreo largo em som limpo sugere chorus/dobras.
        if p.mod == nil, let c = features?.stereoCorrelation, c < 0.55, p.gain < 45 {
            p.mod = .init(type: "StereoCho", params: [("Depth", "40"), ("Rate", "12"), ("Mix", "40")], why: L("a gravação tem imagem estéreo larga (guitarras dobradas ou chorus)"))
        }

        // Monta os módulos.
        var modules: [ToneDesign.Module] = []
        func add(_ key: String, _ on: Bool, _ type: String, _ params: [(String, String)], _ text: String) {
            modules.append(.init(module: key, on: on, type: type, params: params.map { .init(name: $0.0, value: $0.1) }, why: text))
        }
        if let c = p.comp {
            add("COMP", true, c.type, c.params, c.why)
        } else {
            add("COMP", false, "COMP", [], "")
        }
        if let e = p.efx {
            add("EFX", true, e.type, e.params, e.why)
        } else {
            add("EFX", false, "AutoWah", [], "")
        }
        let gain = Int(clamp(Double(p.gain), 0, 100))
        if gain >= 45 {
            add("ZNR", true, "ZNR", [("THRSH", String(gain >= 75 ? 7 : 5))], L("corta o chiado que aparece com ganho alto"))
        } else {
            add("ZNR", false, "ZNR", [], "")
        }
        if p.driveType == "Aco.Sim" {
            add("DRIVE", true, "Aco.Sim", [("Top", "6"), ("Body", "6"), ("Level", String(p.driveLevel))], L("simula violão a partir da guitarra, como nas gravações acústicas do estilo"))
        } else {
            add("DRIVE", true, p.driveType, [("Gain", String(gain)), ("Tone", String(p.tone)), ("Level", String(p.driveLevel))],
                features != nil ? L("%@; ganho %ld ajustado pela saturação medida no clipe", p.driveWhy, gain) : L("%@; ganho %ld típico do estilo", p.driveWhy, gain))
        }
        add("EQ", true, "Equalizer", zip(["160Hz", "400Hz", "800Hz", "3.2kHz", "6.4kHz", "12kHz"], eq).map { ($0, signed($1)) },
            features != nil ? L("curva do estilo com um pouco do equilíbrio de graves e agudos da gravação") : L("curva típica do estilo"))
        add("CAB", true, p.cab, [], L("gabinete para usar no modo DIRECT (fone ou mesa)"))
        if let m = p.mod {
            add("MOD", true, m.type, m.params, m.why)
        } else {
            add("MOD", false, "Chorus", [], "")
        }
        if let d = p.delay, let ms = delayMs {
            let mix = Int(clamp(Double(d.mix) * (0.6 + ambience * 0.8), 4, 60).rounded())
            add("DELAY", true, d.type, [("Time", String(ms)), ("F.B", String(d.feedback)), ("Mix", String(mix))], "\(d.why): \(delayNote)")
        } else {
            add("DELAY", false, "Delay", [], "")
        }
        add("REVERB", true, p.reverbType, [("Decay", String(reverbDecay)), ("Tone", String(reverbTone)), ("Mix", String(reverbMix))],
            features?.decayDBPerSecond != nil ? L("%@ (quantidade pela ambiência medida: %@)", p.reverbWhy, features!.ambienceLabel) : p.reverbWhy)

        // Knobs em destaque.
        var knobs: [ToneDesign.Knob] = []
        if p.driveType == "Aco.Sim" {
            knobs.append(.init(label: "BODY", module: "DRIVE", param: "Body"))
            knobs.append(.init(label: "TOP", module: "DRIVE", param: "Top"))
        } else {
            knobs.append(.init(label: p.gainLabel, module: "DRIVE", param: "Gain"))
            knobs.append(.init(label: "TONE", module: "DRIVE", param: "Tone"))
        }
        if p.delay != nil {
            knobs.append(.init(label: "ECHO", module: "DELAY", param: "Mix"))
        } else {
            knobs.append(.init(label: "SPACE", module: "REVERB", param: "Mix"))
        }

        // Visual.
        let style = makeStyle(genre: genre, profile: p, song: song, band: band, palette: palette, seed: seed)

        // Textos.
        let confidence = known != nil && features != nil ? "média" : "baixa"
        var summary: String
        if known != nil {
            summary = L("Timbre de %@, o estilo de %@ na tabela do app.", genre.label, band)
        } else if hinted != nil {
            summary = L("Timbre de %@ (pistas no título do vídeo).", genre.label)
        } else if fromAudio != nil {
            summary = L("Timbre de %@ (deduzido pelo som do clipe, já que a banda não está na tabela do app).", genre.label)
        } else {
            summary = L("Timbre de %@ (padrão: a banda não está na tabela do app e o áudio não foi medido).", genre.label)
        }
        summary += " \(p.description)"
        if let bpm { summary += " " + L("O delay acompanha o andamento de %ld BPM.", Int(bpm.rounded())) }
        if features == nil { summary += " " + L("Sem escutar o clipe, os ajustes vêm só do estilo.") }

        let name = Patch.sanitizeName(asciiFold(song).replacingOccurrences(of: " ", with: ""))
        return ToneDesign(
            song: song, artist: band, summary: summary, playingTips: p.tips, confidence: confidence,
            patchName: name.isEmpty ? L("Musica") : name, patchLevel: p.patchLevel, modules: modules,
            pedal: .init(target: "VOLUME", min: 0, max: 100), knobs: knobs, style: style)
    }

    // MARK: - Gênero

    public static func genre(forBand band: String) -> Genre? {
        let key = ToneDesign.norm(band.replacingOccurrences(of: "&", with: "e"))
        guard !key.isEmpty else { return nil }
        if let g = bandTable[key] { return g }
        // "The Beatles" × "Beatles", "Ozzy" × "Ozzy Osbourne".
        if key.hasPrefix("THE"), let g = bandTable[String(key.dropFirst(3))] { return g }
        if let g = bandTable["THE" + key] { return g }
        return nil
    }

    static func genre(fromText text: String) -> Genre? {
        let t = text.lowercased()
        let rules: [(Genre, [String])] = [
            (.acoustic, ["acústico", "acustico", "acoustic", "unplugged", "bossa nova", "violão", "sertanejo"]),
            (.metal, ["metal", "thrash", "djent"]),
            (.blues, ["blues"]),
            (.punk, ["punk", "hardcore"]),
            (.jazz, ["jazz"]),
            (.reggae, ["reggae", " ska"]),
            (.surf, ["surf"]),
            (.funk, ["funk"]),
            (.country, ["country"]),
            (.grunge, ["grunge"]),
            (.psychedelic, ["psychedelic", "psicodél", "psicodel"]),
        ]
        return rules.first { _, words in words.contains { t.contains($0) } }?.0
    }

    /// Palpite pelo som quando a banda não é conhecida.
    static func genre(from f: AudioFeatures) -> Genre {
        let dist = clamp((f.flatness - 0.12) / 0.3, 0, 1) * 0.6 + clamp((14 - f.crestDB) / 8, 0, 1) * 0.4
        let fast = (f.bpm ?? 110) > 150
        let wet = (f.decayDBPerSecond ?? -40) > -25
        switch dist {
        case 0.72...: return fast ? .metal : .hardRock
        case 0.5...: return fast ? .punk : .classicRock
        case 0.3...: return wet ? .atmospheric : .alternative
        default: return wet ? .atmospheric : .pop
        }
    }

    // MARK: - Perfis

    struct Module {
        var type: String
        var params: [(String, String)]
        var why: String
    }

    struct DelaySpec {
        var type: String
        var subdivision: Double
        var fixedMs: Int?
        var defaultMs: Int
        var feedback: Int
        var mix: Int
        var why: String
    }

    struct Profile {
        var driveType: String
        var gain: Int
        var tone: Int
        var driveLevel = 70
        var driveWhy: String
        var gainLabel = "GAIN"
        var comp: Module?
        var efx: Module?
        var eq: [Int]
        var cab = "MATCHED"
        var mod: Module?
        var delay: DelaySpec?
        var reverbType: String
        var reverbDecay: Int
        var reverbMix: Int
        var reverbWhy: String
        var patchLevel = 76
        var description: String
        var tips: String
        // Visual
        var body: String
        var ink: String
        var accent: String
        var finishes: [String]
        var fonts: [String]
        var decorations: [String]
        var words: [String]
    }

    static func profile(_ g: Genre) -> Profile {
        switch g {
        case .metal:
            return Profile(driveType: "MetalWRLD", gain: 85, tone: 18, driveLevel: 64, driveWhy: L("amp de alto ganho para riffs pesados"), gainLabel: "BRUTAL",
                           efx: .init(type: "Booster", params: [("Range", "3"), ("Tone", "6"), ("Level", "70")], why: L("empurra o amp e aperta os graves, como um overdrive na frente do amplificador")),
                           eq: [3, -2, -4, 3, 4, 0], cab: "STACK",
                           delay: nil, reverbType: "Room", reverbDecay: 5, reverbMix: 10, reverbWhy: L("sala curta para não embolar a palhetada rápida"),
                           patchLevel: 72,
                           description: L("Distorção pesada com médios recortados e graves firmes, pouco efeito de ambiente para o riff ficar seco e preciso."),
                           tips: L("Palhetada alternada firme com palm mute nas cordas graves; use o captador da ponte. Se embolar, baixe o GAIN antes de mexer no EQ."),
                           body: "#1A1A1A", ink: "#E6E6E6", accent: "#E5261F",
                           finishes: ["worn", "metallic"], fonts: ["gothic", "impact"], decorations: ["lightning", "flames"],
                           words: ["Doom", "Forge", "Inferno", "Riff", "Abyss"])
        case .hardRock:
            return Profile(driveType: "MS Drive", gain: 68, tone: 17, driveLevel: 68, driveWhy: L("Marshall com ganho alto, o som clássico do hard rock"), gainLabel: "CRUNCH",
                           eq: [2, 0, 2, 3, 1, -1], cab: "STACK",
                           delay: .init(type: "AnalogDLY", subdivision: 0.5, defaultMs: 360, feedback: 20, mix: 14, why: L("delay analógico discreto nos solos")),
                           reverbType: "Hall", reverbDecay: 10, reverbMix: 16, reverbWhy: L("hall moderado de palco"),
                           description: L("Crunch forte de amplificador valvulado, médios presentes para os riffs cortarem a mix e um pouco de delay para os solos."),
                           tips: L("Captador da ponte para os riffs; baixe o volume da guitarra para limpar o som nas partes mais leves."),
                           body: "#8E1B1B", ink: "#F7E7C6", accent: "#FFB300",
                           finishes: ["sparkle", "gloss"], fonts: ["impact", "western"], decorations: ["lightning", "stars"],
                           words: ["Thunder", "Highway", "Rocket", "Volt", "Stack"])
        case .classicRock:
            return Profile(driveType: "MS Crunch", gain: 50, tone: 16, driveLevel: 72, driveWhy: L("Marshall plexi em crunch, base do rock dos anos 60–70"), gainLabel: "CRUNCH",
                           eq: [1, 1, 3, 2, 0, -2], cab: "STACK",
                           delay: .init(type: "AnalogDLY", subdivision: 0.5, defaultMs: 380, feedback: 18, mix: 12, why: L("eco analógico curto")),
                           reverbType: "Room", reverbDecay: 10, reverbMix: 18, reverbWhy: L("sala de estúdio"),
                           description: L("Crunch de amplificador valvulado com médios quentes, que responde à palhetada: forte suja, leve limpa."),
                           tips: L("Varie a força da palhetada e o volume da guitarra: o crunch responde. Captador do braço para solos mais macios."),
                           body: "#2F5D50", ink: "#F3E9D2", accent: "#F2A541",
                           finishes: ["gloss", "worn"], fonts: ["copperplate", "western"], decorations: ["stars", "stripes"],
                           words: ["Vintage", "Road", "Fever", "Classic", "Revival"])
        case .punk:
            return Profile(driveType: "Dist +", gain: 72, tone: 19, driveLevel: 70, driveWhy: L("distorção crua e direta"), gainLabel: "FURY",
                           eq: [2, 1, 3, 3, 2, 0], cab: "STACK",
                           delay: nil, reverbType: "Room", reverbDecay: 4, reverbMix: 8, reverbWhy: L("quase seco, do jeito do punk"),
                           patchLevel: 78,
                           description: L("Distorção crua com médios na frente e quase nenhum efeito: o som é a palhetada."),
                           tips: L("Power chords com palhetada para baixo, rápida e constante, no captador da ponte."),
                           body: "#F2E21B", ink: "#111111", accent: "#E4002B",
                           finishes: ["matte", "worn"], fonts: ["marker", "impact"], decorations: ["checker", "lightning"],
                           words: ["Riot", "Noise", "Rush", "Kick", "Garage"])
        case .grunge:
            return Profile(driveType: "GreatMuff", gain: 70, tone: 13, driveLevel: 70, driveWhy: L("fuzz grosso estilo Big Muff, base do som de Seattle"), gainLabel: "FUZZ",
                           eq: [4, 2, -2, 2, 1, -2], cab: "STACK",
                           mod: nil, delay: nil, reverbType: "Room", reverbDecay: 8, reverbMix: 14, reverbWhy: L("sala de garagem"),
                           description: L("Fuzz grosso e escuro, médios cavados e graves fartos; alterne com partes limpas na dinâmica do estilo."),
                           tips: L("Estrofes limpas (baixe o volume da guitarra) e refrões no talo. Captador da ponte com o tone um pouco fechado."),
                           body: "#4A5240", ink: "#EDE6D3", accent: "#C8553D",
                           finishes: ["worn", "matte"], fonts: ["typewriter", "marker"], decorations: ["none", "diamonds"],
                           words: ["Sludge", "Rain", "Static", "Fuzz", "Flannel"])
        case .alternative:
            return Profile(driveType: "VX Combo", gain: 38, tone: 18, driveLevel: 74, driveWhy: L("combo Vox em crunch leve, brilhante e articulado"), gainLabel: "DRIVE",
                           eq: [0, -1, 2, 3, 2, 0], cab: "COMBO",
                           delay: .init(type: "Delay", subdivision: 0.75, defaultMs: 420, feedback: 26, mix: 16, why: L("delay rítmico")),
                           reverbType: "Room", reverbDecay: 12, reverbMix: 20, reverbWhy: L("sala aberta"),
                           description: L("Crunch leve e brilhante de combo, notas separadas nos acordes e um delay rítmico no fundo."),
                           tips: L("Acordes abertos e arpejos com captador do meio ou da ponte; deixe as notas soarem."),
                           body: "#2B4C7E", ink: "#F5F5F5", accent: "#FF6F59",
                           finishes: ["gloss", "matte"], fonts: ["futura", "rounded"], decorations: ["circles", "skyline"],
                           words: ["Echo", "Signal", "Static", "Paper", "Neon"])
        case .atmospheric:
            return Profile(driveType: "Z Clean", gain: 30, tone: 18, driveLevel: 74, driveWhy: L("limpo com um toque de saturação"), gainLabel: "EDGE",
                           comp: .init(type: "COMP", params: [("Sense", "5"), ("ATTCK", "Fast"), ("Level", "70")], why: L("iguala as notas para o delay repetir por igual")),
                           eq: [-2, -1, 1, 3, 3, 1], cab: "COMBO",
                           mod: .init(type: "Chorus", params: [("Depth", "30"), ("Rate", "10"), ("Mix", "30")], why: L("chorus suave para abrir o som")),
                           delay: .init(type: "PingPongD", subdivision: 0.75, defaultMs: 450, feedback: 40, mix: 32, why: L("delay em colcheia pontuada, a assinatura do estilo")),
                           reverbType: "Hall", reverbDecay: 20, reverbMix: 32, reverbWhy: L("hall longo para criar espaço"),
                           patchLevel: 74,
                           description: L("Guitarra limpa e brilhante cercada de delay rítmico e reverb longo: as repetições completam o ritmo."),
                           tips: L("Toque notas simples em colcheias e deixe o delay preencher. O tempo do delay precisa casar com o da música."),
                           body: "#1F3A5F", ink: "#E8F1FF", accent: "#7FDBFF",
                           finishes: ["metallic", "gloss"], fonts: ["futura", "didot"], decorations: ["waves", "circles"],
                           words: ["Horizon", "Aurora", "Drift", "Halo", "Skyline"])
        case .psychedelic:
            return Profile(driveType: "FuzzSmile", gain: 66, tone: 15, driveLevel: 70, driveWhy: L("Fuzz Face, o fuzz dos anos 60"), gainLabel: "FUZZ",
                           efx: .init(type: "PedalCry", params: [("Freq", "26"), ("DryMX", "0"), ("Level", "70")], why: L("wah: ligue o pedal de expressão em EFX para usar")),
                           eq: [2, 1, 2, 1, 0, -2], cab: "COMBO",
                           mod: .init(type: "Phaser", params: [("Rate", "8"), ("Color", "4 STG"), ("Level", "70")], why: L("phaser lento girando o som")),
                           delay: .init(type: "AnalogDLY", subdivision: 1.0, defaultMs: 480, feedback: 34, mix: 20, why: L("eco analógico longo")),
                           reverbType: "Spring", reverbDecay: 14, reverbMix: 24, reverbWhy: L("mola de amplificador vintage"),
                           description: L("Fuzz vintage com phaser e eco analógico: som que gira e se espalha."),
                           tips: L("Solos com bends largos; mexa no volume da guitarra para ir do fuzz ao quase limpo."),
                           body: "#5B1A6E", ink: "#F7E3B5", accent: "#FF4FD8",
                           finishes: ["sparkle", "gloss"], fonts: ["psychedelic", "chalk"], decorations: ["circles", "waves"],
                           words: ["Haze", "Prism", "Mirage", "Kaleido", "Cosmic"])
        case .blues:
            return Profile(driveType: "US Blues", gain: 40, tone: 16, driveLevel: 74, driveWhy: L("Fender Tweed quase saturando"), gainLabel: "GROWL",
                           efx: .init(type: "Booster", params: [("Range", "2"), ("Tone", "6"), ("Level", "72")], why: L("um empurrão no amplificador, como um Tube Screamer")),
                           eq: [0, 2, 3, 1, -1, -3], cab: "TWEED",
                           delay: .init(type: "AnalogDLY", subdivision: 0, fixedMs: 110, defaultMs: 110, feedback: 8, mix: 12, why: L("slapback")),
                           reverbType: "Spring", reverbDecay: 12, reverbMix: 20, reverbWhy: L("mola de combo"),
                           description: L("Amp valvulado no limite da saturação com médios gordos: suja quando você ataca e limpa quando toca leve."),
                           tips: L("Bends e vibrato com a mão esquerda; controle a sujeira pela força da palhetada e pelo volume da guitarra."),
                           body: "#1D3557", ink: "#F1E3C8", accent: "#E09F3E",
                           finishes: ["worn", "gloss"], fonts: ["script", "typewriter"], decorations: ["notes", "stripes"],
                           words: ["Crossroad", "Bourbon", "Delta", "Midnight", "Smoke"])
        case .funk:
            return Profile(driveType: "FD Combo", gain: 14, tone: 20, driveLevel: 76, driveWhy: L("Fender limpo e estalado"), gainLabel: "SNAP",
                           comp: .init(type: "COMP", params: [("Sense", "7"), ("ATTCK", "Fast"), ("Level", "72")], why: L("compressão firme para o ataque estalar por igual")),
                           efx: .init(type: "AutoWah", params: [("Sense", "5"), ("Reso", "6"), ("Level", "70")], why: L("auto-wah que abre com a palhetada")),
                           eq: [-2, -1, 2, 3, 2, 0], cab: "COMBO",
                           delay: nil, reverbType: "Room", reverbDecay: 6, reverbMix: 12, reverbWhy: L("sala pequena"),
                           description: L("Limpo, comprimido e estalado, com auto-wah respondendo à palhetada."),
                           tips: L("Levadas em semicolcheias com abafamento da mão esquerda; captador do meio ou da ponte, toque perto da ponte."),
                           body: "#E07A1F", ink: "#2A0E3D", accent: "#7B2CBF",
                           finishes: ["sparkle", "gloss"], fonts: ["rounded", "psychedelic"], decorations: ["stars", "circles"],
                           words: ["Groove", "Strut", "Boogie", "Disco", "Slick"])
        case .pop:
            return Profile(driveType: "Z Clean", gain: 22, tone: 18, driveLevel: 74, driveWhy: L("limpo moderno"), gainLabel: "SHINE",
                           comp: .init(type: "COMP", params: [("Sense", "5"), ("ATTCK", "Fast"), ("Level", "70")], why: L("deixa a guitarra uniforme na mix")),
                           eq: [-2, -1, 1, 2, 2, 1], cab: "COMBO",
                           mod: .init(type: "Chorus", params: [("Depth", "24"), ("Rate", "12"), ("Mix", "24")], why: L("chorus leve para brilhar")),
                           delay: .init(type: "Delay", subdivision: 0.5, defaultMs: 300, feedback: 22, mix: 14, why: L("delay curto em colcheia")),
                           reverbType: "Hall", reverbDecay: 14, reverbMix: 22, reverbWhy: L("hall moderno"),
                           description: L("Limpo, brilhante e comprimido, com chorus e delay discretos para ocupar o fundo da mix."),
                           tips: L("Arpejos e acordes abertos; captador do meio para um som mais cristalino."),
                           body: "#F4A6C1", ink: "#2B1B3D", accent: "#5BC0EB",
                           finishes: ["gloss", "sparkle"], fonts: ["rounded", "futura"], decorations: ["stars", "diamonds"],
                           words: ["Candy", "Glow", "Starlight", "Sugar", "Shine"])
        case .jazz:
            return Profile(driveType: "Z Clean", gain: 8, tone: 9, driveLevel: 74, driveWhy: L("limpo e encorpado"), gainLabel: "WARM",
                           comp: .init(type: "COMP", params: [("Sense", "3"), ("ATTCK", "Slow"), ("Level", "70")], why: L("compressão suave")),
                           eq: [2, 2, 0, -2, -4, -6], cab: "COMBO",
                           delay: nil, reverbType: "Room", reverbDecay: 10, reverbMix: 16, reverbWhy: L("sala de clube"),
                           description: L("Limpo, escuro e redondo, com agudos cortados como numa semiacústica."),
                           tips: L("Captador do braço com o tone da guitarra mais fechado; palhetada leve ou com o polegar."),
                           body: "#F2E8D5", ink: "#3A2A1A", accent: "#B23A48",
                           finishes: ["gloss", "matte"], fonts: ["didot", "script"], decorations: ["notes", "none"],
                           words: ["Blue Note", "Velvet", "Smoky", "Swing", "Lounge"])
        case .country:
            return Profile(driveType: "FD Combo", gain: 24, tone: 22, driveLevel: 74, driveWhy: L("Fender com twang"), gainLabel: "TWANG",
                           comp: .init(type: "COMP", params: [("Sense", "6"), ("ATTCK", "Fast"), ("Level", "72")], why: L("o compressor que todo guitarrista country usa")),
                           eq: [-1, -2, 1, 3, 3, 1], cab: "COMBO",
                           delay: .init(type: "AnalogDLY", subdivision: 0, fixedMs: 120, defaultMs: 120, feedback: 10, mix: 16, why: L("slapback")),
                           reverbType: "Spring", reverbDecay: 10, reverbMix: 16, reverbWhy: L("mola"),
                           description: L("Limpo estalado com compressão e slapback: o twang do country."),
                           tips: L("Captador da ponte, híbrido (palheta + dedos) e double stops com bends."),
                           body: "#C47A3A", ink: "#2B1B10", accent: "#FFE08A",
                           finishes: ["worn", "gloss"], fonts: ["western", "typewriter"], decorations: ["stars", "stripes"],
                           words: ["Rodeo", "Dust", "Ranch", "Outlaw", "Prairie"])
        case .surf:
            return Profile(driveType: "FD Combo", gain: 18, tone: 22, driveLevel: 76, driveWhy: L("Fender limpo e brilhante"), gainLabel: "SURF",
                           eq: [-1, 0, 1, 3, 3, 1], cab: "COMBO",
                           mod: .init(type: "Vibrato", params: [("Depth", "20"), ("Rate", "12"), ("Bal", "50")], why: L("vibrato leve")),
                           delay: nil, reverbType: "Spring", reverbDecay: 22, reverbMix: 48, reverbWhy: L("muita mola, a assinatura da surf music"),
                           description: L("Limpo brilhante afogado em reverb de mola."),
                           tips: L("Palhetada alternada rápida (tremolo picking) nas cordas graves; captador da ponte."),
                           body: "#3FB7C9", ink: "#FFFFFF", accent: "#FFD23F",
                           finishes: ["gloss", "sparkle"], fonts: ["rounded", "marker"], decorations: ["waves", "stripes"],
                           words: ["Wave", "Tide", "Reef", "Pipeline", "Wipeout"])
        case .reggae:
            return Profile(driveType: "FD Combo", gain: 12, tone: 18, driveLevel: 74, driveWhy: L("limpo e seco"), gainLabel: "SKANK",
                           comp: .init(type: "COMP", params: [("Sense", "5"), ("ATTCK", "Fast"), ("Level", "70")], why: L("ataque curto e igual")),
                           eq: [-4, -2, 2, 3, 1, -1], cab: "COMBO",
                           mod: .init(type: "Chorus", params: [("Depth", "20"), ("Rate", "10"), ("Mix", "20")], why: L("chorus sutil")),
                           delay: .init(type: "Echo", subdivision: 0.75, defaultMs: 420, feedback: 30, mix: 16, why: L("eco no contratempo")),
                           reverbType: "Spring", reverbDecay: 10, reverbMix: 16, reverbWhy: L("mola curta"),
                           description: L("Limpo, sem graves e com ataque curto para o contratempo, com um eco de fundo."),
                           tips: L("Acordes curtos no contratempo, abafados logo depois; captador do meio ou da ponte."),
                           body: "#1E7B3A", ink: "#FFE45C", accent: "#E63228",
                           finishes: ["gloss", "worn"], fonts: ["rounded", "marker"], decorations: ["stripes", "circles"],
                           words: ["Roots", "Island", "Sun", "Irie", "Dub"])
        case .acoustic:
            return Profile(driveType: "Aco.Sim", gain: 0, tone: 15, driveLevel: 72, driveWhy: L("simulador de violão"), gainLabel: "BODY",
                           comp: .init(type: "COMP", params: [("Sense", "4"), ("ATTCK", "Slow"), ("Level", "70")], why: L("compressão leve como num violão gravado")),
                           eq: [-2, 1, 0, 1, 2, 1], cab: "COMBO",
                           delay: nil, reverbType: "Room", reverbDecay: 12, reverbMix: 20, reverbWhy: L("sala de gravação"),
                           description: L("Som de violão simulado, com compressão leve e sala."),
                           tips: L("Use o captador do braço ou do meio e toque com dedos ou palheta leve; acordes cheios."),
                           body: "#D9B98A", ink: "#3B2414", accent: "#2E8B57",
                           finishes: ["gloss", "matte"], fonts: ["script", "didot"], decorations: ["circles", "notes"],
                           words: ["Viola", "Sereno", "Brisa", "Luar", "Raiz"])
        }
    }

    // MARK: - Visual

    static func makeStyle(genre: Genre, profile p: Profile, song: String, band: String, palette: [String], seed: UInt64) -> ToneDesign.Style {
        let colors = palette.compactMap(RGB.init(hex:))
        // Corpo: a cor da capa mais viva; sem uma boa, a do estilo.
        let vivid = colors.filter { $0.saturation > 0.28 && $0.value > 0.22 }
        let body = vivid.max { $0.saturation * 0.7 + $0.value * 0.3 < $1.saturation * 0.7 + $1.value * 0.3 } ?? RGB(hex: p.body)!
        // Destaque: a cor da capa mais distante do corpo, ou a do estilo.
        let accentCandidates = colors.filter { $0.saturation > 0.3 && $0.value > 0.35 && $0.distance(to: body) > 0.35 }
        var accent = accentCandidates.max { $0.distance(to: body) < $1.distance(to: body) } ?? RGB(hex: p.accent)!
        if accent.distance(to: body) < 0.25 { accent = body.luminance > 0.5 ? RGB(r: 0.85, g: 0.1, b: 0.1) : RGB(r: 1, g: 0.85, b: 0.2) }
        // Tinta: a do estilo se contrastar bem; senão, quase branco ou quase preto.
        let genreInk = RGB(hex: p.ink)!
        let ink = body.contrast(with: genreInk) >= 4.5 ? genreInk : (body.luminance > 0.4 ? RGB(r: 0.07, g: 0.07, b: 0.07) : RGB(r: 0.96, g: 0.95, b: 0.92))

        func pick<T>(_ a: [T], _ salt: UInt64) -> T { a[Int((seed &+ salt) % UInt64(a.count))] }
        let name = pedalName(song: song, words: p.words, seed: seed)
        let usedPalette = !vivid.isEmpty
        return ToneDesign.Style(
            pedalName: name,
            subtitle: band.isEmpty ? genre.label : "\(band) · \(genre.label)",
            bodyColor: body.hex, inkColor: ink.hex, accentColor: accent.hex,
            finish: pick(p.finishes, 1), font: pick(p.fonts, 2), decoration: pick(p.decorations, 3),
            rationale: usedPalette
                ? L("Cores tiradas da capa do clipe; fonte, acabamento e grafismo no clima de %@.", genre.label)
                : L("Cores típicas de %@; fonte, acabamento e grafismo no clima de %@.", genre.label, genre.label))
    }

    static func pedalName(song: String, words: [String], seed: UInt64) -> String {
        let clean = song.split(separator: " ").map(String.init).filter { !$0.isEmpty }
        let full = clean.joined(separator: " ")
        if !full.isEmpty, full.count <= 18 { return full }
        // Últimas palavras que cabem.
        var tail: [String] = []
        for w in clean.reversed() {
            let candidate = ([w] + tail).joined(separator: " ")
            if candidate.count > 14 { break }
            tail.insert(w, at: 0)
        }
        let stop: Set<String> = ["the", "a", "of", "o", "de", "do", "da", "e", "and", "to", "in", "no", "na", "um", "uma"]
        if let first = tail.first, stop.contains(first.lowercased()) { tail.removeFirst() }
        if !tail.isEmpty, tail.joined().count >= 4 { return tail.joined(separator: " ") }
        let word = words[Int(seed % UInt64(words.count))]
        if let first = clean.first(where: { !stop.contains($0.lowercased()) }), (first + " " + word).count <= 14 { return first + " " + word }
        return word
    }

    // MARK: - Título

    /// "Banda - Música (Official Video) [HD]" → "Música".
    public static func songTitle(from title: String?, band: String) -> String {
        guard var t = title, !t.isEmpty else { return "" }
        // Tira trechos entre parênteses/colchetes (Official Video, Remastered, Ao Vivo…).
        for (open, close) in [("(", ")"), ("[", "]"), ("【", "】")] {
            while let a = t.range(of: open), let b = t.range(of: close, range: a.upperBound..<t.endIndex) {
                t.removeSubrange(a.lowerBound..<b.upperBound)
            }
        }
        for sep in [" - ", " – ", " — ", " | ", ": "] {
            let parts = t.components(separatedBy: sep)
            if parts.count >= 2 {
                let b = ToneDesign.norm(band)
                if let idx = parts.firstIndex(where: { !b.isEmpty && ToneDesign.norm($0) == b }) {
                    t = parts.enumerated().filter { $0.offset != idx }.map(\.element).joined(separator: " ")
                } else {
                    t = parts[1]
                }
                break
            }
        }
        for junk in ["official music video", "official video", "music video", "videoclipe oficial", "clipe oficial", "official audio", "lyric video", "lyrics", "ft.", "feat."] {
            if let r = t.range(of: junk, options: .caseInsensitive) { t = String(t[..<r.lowerBound]) }
        }
        return t.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
    }

    static func isLive(_ title: String?) -> Bool {
        let t = (title ?? "").lowercased()
        return ["live", "ao vivo", "en vivo", "concert", "show"].contains { t.contains($0) }
    }

    // MARK: - Utilidades

    static func clamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double { min(hi, max(lo, v)) }
    static func signed(_ v: Int) -> String { v > 0 ? "+\(v)" : String(v) }
    static func subdivisionName(_ s: Double) -> String {
        switch s {
        case 0.75: L("colcheia pontuada")
        case 0.5: L("colcheia")
        case 1: L("semínima")
        default: L("%@ tempo", String(s))
        }
    }

    static func asciiFold(_ s: String) -> String {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).capitalized
            .filter { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == " ") }
    }

    /// Hash estável entre execuções (o `hashValue` do Swift muda a cada execução).
    static func stableHash(_ s: String) -> UInt64 {
        var h: UInt64 = 0xcbf2_9ce4_8422_2325
        for b in s.utf8 { h = (h ^ UInt64(b)) &* 0x100_0000_01b3 }
        return h
    }

    struct RGB {
        var r, g, b: Double
        init(r: Double, g: Double, b: Double) { self.r = r; self.g = g; self.b = b }
        init?(hex: String) {
            var s = hex.trimmingCharacters(in: .whitespaces)
            if s.hasPrefix("#") { s.removeFirst() }
            guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
            r = Double((v >> 16) & 0xFF) / 255; g = Double((v >> 8) & 0xFF) / 255; b = Double(v & 0xFF) / 255
        }
        var hex: String { String(format: "#%02X%02X%02X", Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded())) }
        var value: Double { max(r, g, b) }
        var saturation: Double { let mx = max(r, g, b); return mx == 0 ? 0 : (mx - min(r, g, b)) / mx }
        var luminance: Double {
            func lin(_ c: Double) -> Double { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
            return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
        }
        func contrast(with o: RGB) -> Double {
            let a = luminance, b = o.luminance
            return (max(a, b) + 0.05) / (min(a, b) + 0.05)
        }
        func distance(to o: RGB) -> Double { sqrt(pow(r - o.r, 2) + pow(g - o.g, 2) + pow(b - o.b, 2)) }
    }

    // MARK: - Tabela de bandas (nomes normalizados na busca)

    static let bandTable: [String: Genre] = {
        let groups: [(Genre, [String])] = [
            (.metal, ["Metallica", "Megadeth", "Slayer", "Anthrax", "Testament", "Iron Maiden", "Black Sabbath", "Judas Priest", "Dio",
                      "Ozzy Osbourne", "Ozzy", "Pantera", "Sepultura", "Soulfly", "Angra", "Shaman", "Viper", "Krisiun", "Korzus", "Torture Squad",
                      "Slipknot", "System of a Down", "Korn", "Avenged Sevenfold", "Lamb of God", "Gojira", "Mastodon", "Tool", "Rammstein",
                      "Linkin Park", "Trivium", "Dream Theater", "Disturbed", "Bring Me the Horizon", "Machine Head", "Opeth", "Meshuggah",
                      "Children of Bodom", "Arch Enemy", "Nightwish", "Helloween", "Manowar", "Motorhead", "Motörhead", "Deftones",
                      "Avenged", "Five Finger Death Punch", "Papa Roach", "Godsmack", "Alter Bridge", "Sabaton", "Ghost", "Halestorm"]),
            (.hardRock, ["AC/DC", "ACDC", "Guns N' Roses", "Guns N Roses", "Van Halen", "Led Zeppelin", "Deep Purple", "Aerosmith", "Kiss",
                         "Def Leppard", "Bon Jovi", "Scorpions", "Whitesnake", "Mötley Crüe", "Motley Crue", "Thin Lizzy", "Rainbow",
                         "Foo Fighters", "Queens of the Stone Age", "Audioslave", "Velvet Revolver", "Skid Row", "Europe", "Slash",
                         "Rage Against the Machine", "Royal Blood", "The White Stripes", "Jack White", "Greta Van Fleet", "Pitty",
                         "Rush", "Extreme", "Mr. Big", "Ratt", "Cinderella", "Poison", "Airbourne", "The Darkness", "Wolfmother", "Kings X"]),
            (.classicRock, ["The Beatles", "The Rolling Stones", "The Who", "Creedence Clearwater Revival", "CCR", "Eagles", "Queen",
                            "Lynyrd Skynyrd", "Dire Straits", "Mark Knopfler", "Tom Petty", "Tom Petty and the Heartbreakers", "Bruce Springsteen",
                            "Boston", "Kansas", "Bryan Adams", "The Kinks", "Chuck Berry", "Elvis Presley", "Bob Dylan", "Neil Young",
                            "Fleetwood Mac", "Toto", "Journey", "Foreigner", "Status Quo", "Bad Company", "Lenny Kravitz",
                            "Barão Vermelho", "Barao Vermelho", "Raul Seixas", "Rita Lee", "Roberto Carlos", "Erasmo Carlos", "Engenheiros do Hawaii",
                            "Celso Blues Boy", "Frejat", "Cazuza", "Ultraje a Rigor", "Camisa de Vênus", "Camisa de Venus"]),
            (.punk, ["Ramones", "Sex Pistols", "The Clash", "Green Day", "Blink-182", "Blink 182", "The Offspring", "Bad Religion", "NOFX",
                     "Sum 41", "Misfits", "Dead Kennedys", "Rancid", "Social Distortion", "Paramore", "My Chemical Romance", "Simple Plan",
                     "Good Charlotte", "Rise Against", "Pennywise", "Millencolin", "Raimundos", "Charlie Brown Jr", "Charlie Brown Jr.",
                     "CPM 22", "Titãs", "Titas", "Capital Inicial", "Garotos Podres", "Ratos de Porão", "Ratos de Porao", "Inocentes",
                     "NX Zero", "Dead Fish", "Ira!", "Ira", "Plebe Rude", "Ultraje"]),
            (.grunge, ["Nirvana", "Pearl Jam", "Soundgarden", "Alice in Chains", "Stone Temple Pilots", "Silverchair", "Bush", "Mudhoney",
                       "The Smashing Pumpkins", "Smashing Pumpkins", "Hole", "Temple of the Dog", "Screaming Trees", "Chris Cornell",
                       "Dinosaur Jr", "Sonic Youth", "Melvins", "Eddie Vedder"]),
            (.alternative, ["Radiohead", "Arctic Monkeys", "The Strokes", "The Killers", "Muse", "Oasis", "Blur", "Franz Ferdinand",
                            "Interpol", "The Smiths", "The Cure", "Joy Division", "New Order", "Pixies", "R.E.M.", "REM", "Weezer",
                            "Kings of Leon", "Placebo", "Incubus", "30 Seconds to Mars", "Thirty Seconds to Mars", "The Libertines",
                            "Kaiser Chiefs", "Bloc Party", "Vampire Weekend", "Cage the Elephant", "The Black Angels", "The Police",
                            "Los Hermanos", "Legião Urbana", "Legiao Urbana", "Biquini Cavadão", "Biquini Cavadao", "Detonautas",
                            "Fresno", "Scalene", "Supercombo", "Vanguart", "Nação Zumbi", "Nacao Zumbi", "Chico Science", "O Rappa",
                            "Pato Fu", "Paralamas", "Arcade Fire", "The National", "Editors", "Yeah Yeah Yeahs", "Snow Patrol", "Keane"]),
            (.atmospheric, ["U2", "Coldplay", "Explosions in the Sky", "Sigur Rós", "Sigur Ros", "Mogwai", "My Bloody Valentine",
                            "Slowdive", "Ride", "Cocteau Twins", "M83", "Hammock", "Lifehouse", "Switchfoot", "The Edge", "Hillsong United",
                            "Hillsong", "Bethel Music", "Elevation Worship", "Diante do Trono", "Planetshakers", "Jesus Culture",
                            "Angels & Airwaves", "Angels and Airwaves", "The War on Drugs", "Beach House", "DIIV"]),
            (.psychedelic, ["Pink Floyd", "Jimi Hendrix", "The Jimi Hendrix Experience", "Cream", "The Doors", "Jefferson Airplane",
                            "Tame Impala", "Os Mutantes", "Mutantes", "King Gizzard and the Lizard Wizard", "King Gizzard", "Khruangbin",
                            "Pond", "Temples", "Boogarins", "Terno Rei", "O Terno", "Grateful Dead", "Santana", "Iron Butterfly",
                            "Steppenwolf", "Blue Cheer", "Kula Shaker", "Rodrigo Amarante"]),
            (.blues, ["B.B. King", "BB King", "Stevie Ray Vaughan", "Eric Clapton", "Gary Clark Jr", "Gary Clark Jr.", "John Mayer",
                      "Joe Bonamassa", "The Black Keys", "Black Keys", "Buddy Guy", "Albert King", "Freddie King", "Muddy Waters",
                      "ZZ Top", "Derek Trucks", "Tedeschi Trucks Band", "Robert Cray", "Rory Gallagher", "Gary Moore", "The Allman Brothers Band",
                      "Allman Brothers", "John Lee Hooker", "Kenny Wayne Shepherd", "Philip Sayce", "Blues Etílicos", "Blues Eticos", "Nuno Mindelis"]),
            (.funk, ["Red Hot Chili Peppers", "RHCP", "Jamiroquai", "Prince", "Chic", "Nile Rodgers", "Earth Wind and Fire", "Earth Wind e Fire",
                     "Vulfpeck", "Cory Wong", "Tower of Power", "Parliament", "Funkadelic", "Kool and the Gang", "Daft Punk",
                     "Jota Quest", "Tim Maia", "Banda Black Rio", "Cassiano", "Bruno Mars", "Silk Sonic", "Anderson Paak"]),
            (.pop, ["Taylor Swift", "Ed Sheeran", "Maroon 5", "Michael Jackson", "Imagine Dragons", "OneRepublic", "Shawn Mendes",
                    "Harry Styles", "Dua Lipa", "The 1975", "Lady Gaga", "Katy Perry", "Olivia Rodrigo", "Billie Eilish", "Justin Bieber",
                    "The Weeknd", "Kid Abelha", "Lulu Santos", "Skank", "Roupa Nova", "Anavitória", "Anavitoria",
                    "Tiago Iorc", "Melim", "Vitor Kley", "Ivete Sangalo", "Marina Sena", "Luísa Sonza", "Luisa Sonza", "Biquini", "Blitz",
                    "Paula Fernandes", "Sandy e Junior", "Sandy & Junior", "Rouge", "Nando Reis", "Fernanda Abreu", "Ritchie"]),
            (.jazz, ["Pat Metheny", "Wes Montgomery", "George Benson", "Joe Pass", "Jim Hall", "John Scofield", "Django Reinhardt",
                     "Pat Martino", "Kurt Rosenwinkel", "Bill Frisell", "Larry Carlton", "Lee Ritenour", "Hélio Delmiro", "Helio Delmiro",
                     "Toninho Horta", "Romero Lubambo", "Miles Davis", "John Coltrane", "Herbie Hancock", "Snarky Puppy"]),
            (.country, ["Johnny Cash", "Brad Paisley", "Keith Urban", "Dolly Parton", "Chris Stapleton", "Garth Brooks", "Shania Twain",
                        "Willie Nelson", "Merle Haggard", "Vince Gill", "Albert Lee", "Brent Mason", "Luke Bryan", "Carrie Underwood",
                        "Zac Brown Band", "Blake Shelton", "Morgan Wallen", "Lady A", "Lady Antebellum"]),
            (.surf, ["The Ventures", "Ventures", "Dick Dale", "The Beach Boys", "Beach Boys", "The Shadows", "Los Straitjackets",
                     "The Chantays", "The Surfaris", "The Trashmen", "Os Incríveis", "Os Incriveis", "The Pyramids"]),
            (.reggae, ["Bob Marley", "Bob Marley and the Wailers", "Bob Marley & The Wailers", "The Wailers", "Peter Tosh", "Jimmy Cliff",
                       "UB40", "Sublime", "Slightly Stoopid", "Rebelution", "Natiruts", "Cidade Negra", "Os Paralamas do Sucesso",
                       "Paralamas do Sucesso", "Planta e Raiz", "Armandinho", "Maneva", "Tribo de Jah", "Alma Djem", "Ponto de Equilíbrio",
                       "Ponto de Equilibrio", "Gilberto Gil", "Steel Pulse", "Toots and the Maytals", "Damian Marley"]),
            (.acoustic, ["Tom Jobim", "João Gilberto", "Joao Gilberto", "Djavan", "Caetano Veloso", "Chico Buarque", "Milton Nascimento",
                         "Marisa Monte", "Jack Johnson", "Vinicius de Moraes", "Toquinho", "Baden Powell", "Gal Costa", "Elis Regina",
                         "Maria Bethânia", "Maria Bethania", "Zé Ramalho", "Ze Ramalho", "Alceu Valença", "Alceu Valenca", "Oswaldo Montenegro",
                         "Almir Sater", "Renato Teixeira", "Chitãozinho e Xororó", "Chitaozinho e Xororo", "Zezé Di Camargo e Luciano",
                         "Zeze Di Camargo e Luciano", "Jorge e Mateus", "Henrique e Juliano", "Marília Mendonça", "Marilia Mendonca",
                         "Gusttavo Lima", "Luan Santana", "Victor e Leo", "Bruno e Marrone", "Simon and Garfunkel",
                         "Simon & Garfunkel", "Cat Stevens", "James Taylor", "Damien Rice", "José González", "Jose Gonzalez", "Tracy Chapman",
                         "Lenine", "Vander Lee", "Lô Borges", "Lo Borges", "Clube da Esquina", "Novos Baianos", "Mumford & Sons", "Mumford and Sons"]),
        ]
        var t: [String: Genre] = [:]
        for (g, names) in groups {
            for n in names { t[ToneDesign.norm(n.replacingOccurrences(of: "&", with: "e"))] = g }
        }
        return t
    }()
}
