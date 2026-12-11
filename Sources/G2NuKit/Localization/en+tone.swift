// Traduções português → inglês (tone). Chave = texto exato usado em L("…").

extension EnglishStrings {
    static let tone: [String: String] = [
        // Catalog
        "♩ sinc %ld": "♩ sync %ld",

        // ToneDesign (avisos ao montar o patch)
        "%@: tipo \"%@\" não existe; usei %@.": "%@: type \"%@\" doesn't exist; used %@ instead.",
        "%@ %@: valor \"%@\" inválido; usei o meio da faixa.": "%@ %@: invalid value \"%@\"; used the middle of the range.",
        "%@ %@: sem valor; usei o meio da faixa.": "%@ %@: no value; used the middle of the range.",

        // ToneAnalyzer
        "indeterminada": "undetermined",
        "muita ambiência (reverb/delay longos)": "lots of ambience (long reverb/delay)",
        "ambiência média": "medium ambience",
        "som seco": "dry sound",
        "Trecho analisado: %.0f s da mix completa (não é a guitarra isolada).": "Analyzed excerpt: %.0f s of the full mix (not the isolated guitar).",
        "Andamento estimado: %.0f BPM (confiança %.0f%%).": "Estimated tempo: %.0f BPM (confidence %.0f%%).",
        "Nível RMS: %.1f dBFS; fator de crista: %.1f dB (abaixo de ~10 dB sugere muita compressão/saturação).": "RMS level: %.1f dBFS; crest factor: %.1f dB (below ~10 dB suggests heavy compression/saturation).",
        "Centroide espectral: %.0f Hz; planicidade: %.2f (0 = tonal/limpo, 1 = ruidoso/saturado).": "Spectral centroid: %.0f Hz; flatness: %.2f (0 = tonal/clean, 1 = noisy/saturated).",
        "Bandas do EQ relativas a um som equilibrado: %@.": "EQ bands relative to a balanced sound: %@.",
        "Queda depois dos ataques: %.0f dB/s → %@.": "Decay after attacks: %.0f dB/s → %@.",
        "Correlação estéreo E/D: %.2f (abaixo de ~0,6 = imagem larga: chorus, delay estéreo ou guitarras dobradas).": "L/R stereo correlation: %.2f (below ~0.6 = wide image: chorus, stereo delay or double-tracked guitars).",

        // Estilos
        "rock clássico": "classic rock",
        "rock alternativo": "alternative rock",
        "rock atmosférico": "atmospheric rock",
        "psicodélico": "psychedelic",
        "acústico / MPB": "acoustic / MPB",

        // Delay
        "slapback curto (%ld ms)": "short slapback (%ld ms)",
        "%@ a %ld BPM (%ld ms)": "%@ at %ld BPM (%ld ms)",
        "%ld ms (andamento não medido)": "%ld ms (tempo not measured)",
        "colcheia pontuada": "dotted eighth note",
        "colcheia": "eighth note",
        "semínima": "quarter note",
        "%@ tempo": "%@ beat",

        // Motivos dos módulos (montagem)
        "a gravação tem imagem estéreo larga (guitarras dobradas ou chorus)": "the recording has a wide stereo image (double-tracked guitars or chorus)",
        "corta o chiado que aparece com ganho alto": "cuts the hiss that comes with high gain",
        "simula violão a partir da guitarra, como nas gravações acústicas do estilo": "simulates an acoustic guitar from your electric, like the style's acoustic recordings",
        "%@; ganho %ld ajustado pela saturação medida no clipe": "%@; gain %ld adjusted to the saturation measured in the clip",
        "%@; ganho %ld típico do estilo": "%@; gain %ld, typical for the style",
        "curva do estilo com um pouco do equilíbrio de graves e agudos da gravação": "the style's curve with a bit of the recording's bass/treble balance",
        "curva típica do estilo": "the style's typical curve",
        "gabinete para usar no modo DIRECT (fone ou mesa)": "cabinet for DIRECT mode (headphones or mixer)",
        "%@ (quantidade pela ambiência medida: %@)": "%@ (amount set by the measured ambience: %@)",

        // Resumo
        "Timbre de %@, o estilo de %@ na tabela do app.": "%@ tone, the style listed for %@ in the app's table.",
        "Timbre de %@ (pistas no título do vídeo).": "%@ tone (hints in the video title).",
        "Timbre de %@ (deduzido pelo som do clipe, já que a banda não está na tabela do app).": "%@ tone (inferred from the clip's sound, since the band isn't in the app's table).",
        "Timbre de %@ (padrão: a banda não está na tabela do app e o áudio não foi medido).": "%@ tone (default: the band isn't in the app's table and the audio wasn't measured).",
        "O delay acompanha o andamento de %ld BPM.": "The delay follows the %ld BPM tempo.",
        "Sem escutar o clipe, os ajustes vêm só do estilo.": "Without listening to the clip, the settings come from the style alone.",
        "Musica": "Song",

        // Visual
        "Cores tiradas da capa do clipe; fonte, acabamento e grafismo no clima de %@.": "Colors taken from the video thumbnail; font, finish and graphics in a %@ mood.",
        "Cores típicas de %@; fonte, acabamento e grafismo no clima de %@.": "Typical %@ colors; font, finish and graphics in a %@ mood.",

        // Metal
        "amp de alto ganho para riffs pesados": "high-gain amp for heavy riffs",
        "empurra o amp e aperta os graves, como um overdrive na frente do amplificador": "pushes the amp and tightens the lows, like an overdrive in front of the amp",
        "sala curta para não embolar a palhetada rápida": "short room so fast picking doesn't get muddy",
        "Distorção pesada com médios recortados e graves firmes, pouco efeito de ambiente para o riff ficar seco e preciso.": "Heavy distortion with scooped mids and tight lows, little ambience so the riff stays dry and precise.",
        "Palhetada alternada firme com palm mute nas cordas graves; use o captador da ponte. Se embolar, baixe o GAIN antes de mexer no EQ.": "Firm alternate picking with palm muting on the low strings; use the bridge pickup. If it gets muddy, lower GAIN before touching the EQ.",

        // Hard rock
        "Marshall com ganho alto, o som clássico do hard rock": "high-gain Marshall, the classic hard rock sound",
        "delay analógico discreto nos solos": "subtle analog delay for solos",
        "hall moderado de palco": "moderate stage hall",
        "Crunch forte de amplificador valvulado, médios presentes para os riffs cortarem a mix e um pouco de delay para os solos.": "Strong tube-amp crunch, present mids so riffs cut through the mix, and a touch of delay for solos.",
        "Captador da ponte para os riffs; baixe o volume da guitarra para limpar o som nas partes mais leves.": "Bridge pickup for riffs; roll back the guitar volume to clean up the lighter parts.",

        // Rock clássico
        "Marshall plexi em crunch, base do rock dos anos 60–70": "crunchy Marshall plexi, the foundation of '60s–'70s rock",
        "eco analógico curto": "short analog echo",
        "sala de estúdio": "studio room",
        "Crunch de amplificador valvulado com médios quentes, que responde à palhetada: forte suja, leve limpa.": "Tube-amp crunch with warm mids that responds to your picking: hit hard for grit, play soft for clean.",
        "Varie a força da palhetada e o volume da guitarra: o crunch responde. Captador do braço para solos mais macios.": "Vary your picking strength and guitar volume: the crunch responds. Neck pickup for smoother solos.",

        // Punk
        "distorção crua e direta": "raw, straight-ahead distortion",
        "quase seco, do jeito do punk": "almost dry, the punk way",
        "Distorção crua com médios na frente e quase nenhum efeito: o som é a palhetada.": "Raw distortion with forward mids and almost no effects: the sound is in the picking.",
        "Power chords com palhetada para baixo, rápida e constante, no captador da ponte.": "Power chords with fast, steady downstrokes on the bridge pickup.",

        // Grunge
        "fuzz grosso estilo Big Muff, base do som de Seattle": "thick Big Muff-style fuzz, the core of the Seattle sound",
        "sala de garagem": "garage room",
        "Fuzz grosso e escuro, médios cavados e graves fartos; alterne com partes limpas na dinâmica do estilo.": "Thick, dark fuzz with scooped mids and plenty of low end; alternate with clean parts, as the style's dynamics call for.",
        "Estrofes limpas (baixe o volume da guitarra) e refrões no talo. Captador da ponte com o tone um pouco fechado.": "Clean verses (roll back the guitar volume) and choruses wide open. Bridge pickup with the tone knob rolled back a bit.",

        // Alternativo
        "combo Vox em crunch leve, brilhante e articulado": "Vox combo with light crunch, bright and articulate",
        "delay rítmico": "rhythmic delay",
        "sala aberta": "open room",
        "Crunch leve e brilhante de combo, notas separadas nos acordes e um delay rítmico no fundo.": "Light, bright combo crunch, chord notes ringing apart, and a rhythmic delay in the background.",
        "Acordes abertos e arpejos com captador do meio ou da ponte; deixe as notas soarem.": "Open chords and arpeggios on the middle or bridge pickup; let the notes ring.",

        // Atmosférico
        "limpo com um toque de saturação": "clean with a touch of breakup",
        "iguala as notas para o delay repetir por igual": "evens out the notes so the delay repeats evenly",
        "chorus suave para abrir o som": "gentle chorus to widen the sound",
        "delay em colcheia pontuada, a assinatura do estilo": "dotted-eighth delay, the style's signature",
        "hall longo para criar espaço": "long hall to create space",
        "Guitarra limpa e brilhante cercada de delay rítmico e reverb longo: as repetições completam o ritmo.": "Clean, bright guitar surrounded by rhythmic delay and long reverb: the repeats complete the rhythm.",
        "Toque notas simples em colcheias e deixe o delay preencher. O tempo do delay precisa casar com o da música.": "Play single notes in eighths and let the delay fill in. The delay time has to match the song's tempo.",

        // Psicodélico
        "Fuzz Face, o fuzz dos anos 60": "Fuzz Face, the '60s fuzz",
        "wah: ligue o pedal de expressão em EFX para usar": "wah: assign the expression pedal to EFX to use it",
        "phaser lento girando o som": "slow phaser swirling the sound",
        "eco analógico longo": "long analog echo",
        "mola de amplificador vintage": "vintage amp spring",
        "Fuzz vintage com phaser e eco analógico: som que gira e se espalha.": "Vintage fuzz with phaser and analog echo: a sound that swirls and spreads.",
        "Solos com bends largos; mexa no volume da guitarra para ir do fuzz ao quase limpo.": "Solos with wide bends; use the guitar volume to go from fuzz to nearly clean.",

        // Blues
        "Fender Tweed quase saturando": "Fender Tweed on the edge of breakup",
        "um empurrão no amplificador, como um Tube Screamer": "a push into the amp, like a Tube Screamer",
        "slapback": "slapback",
        "mola de combo": "combo spring",
        "Amp valvulado no limite da saturação com médios gordos: suja quando você ataca e limpa quando toca leve.": "Tube amp on the edge of breakup with fat mids: it gets dirty when you dig in and cleans up when you play softly.",
        "Bends e vibrato com a mão esquerda; controle a sujeira pela força da palhetada e pelo volume da guitarra.": "Bends and vibrato with your fretting hand; control the dirt with picking strength and the guitar volume.",

        // Funk
        "Fender limpo e estalado": "clean, snappy Fender",
        "compressão firme para o ataque estalar por igual": "firm compression so every attack snaps evenly",
        "auto-wah que abre com a palhetada": "auto-wah that opens with your picking",
        "sala pequena": "small room",
        "Limpo, comprimido e estalado, com auto-wah respondendo à palhetada.": "Clean, compressed and snappy, with auto-wah responding to your picking.",
        "Levadas em semicolcheias com abafamento da mão esquerda; captador do meio ou da ponte, toque perto da ponte.": "Sixteenth-note strumming with fretting-hand muting; middle or bridge pickup, pick near the bridge.",

        // Pop
        "limpo moderno": "modern clean",
        "deixa a guitarra uniforme na mix": "keeps the guitar even in the mix",
        "chorus leve para brilhar": "light chorus for shimmer",
        "delay curto em colcheia": "short eighth-note delay",
        "hall moderno": "modern hall",
        "Limpo, brilhante e comprimido, com chorus e delay discretos para ocupar o fundo da mix.": "Clean, bright and compressed, with subtle chorus and delay to fill the back of the mix.",
        "Arpejos e acordes abertos; captador do meio para um som mais cristalino.": "Arpeggios and open chords; middle pickup for a more crystalline sound.",

        // Jazz
        "limpo e encorpado": "clean and full-bodied",
        "compressão suave": "gentle compression",
        "sala de clube": "club room",
        "Limpo, escuro e redondo, com agudos cortados como numa semiacústica.": "Clean, dark and round, with rolled-off highs like a semi-hollow guitar.",
        "Captador do braço com o tone da guitarra mais fechado; palhetada leve ou com o polegar.": "Neck pickup with the guitar's tone knob rolled back; light picking or use your thumb.",

        // Country
        "Fender com twang": "twangy Fender",
        "o compressor que todo guitarrista country usa": "the compressor every country guitarist uses",
        "mola": "spring",
        "Limpo estalado com compressão e slapback: o twang do country.": "Snappy clean with compression and slapback: country twang.",
        "Captador da ponte, híbrido (palheta + dedos) e double stops com bends.": "Bridge pickup, hybrid picking (pick + fingers) and double stops with bends.",

        // Surf
        "Fender limpo e brilhante": "clean, bright Fender",
        "vibrato leve": "light vibrato",
        "muita mola, a assinatura da surf music": "lots of spring, the signature of surf music",
        "Limpo brilhante afogado em reverb de mola.": "Bright clean drenched in spring reverb.",
        "Palhetada alternada rápida (tremolo picking) nas cordas graves; captador da ponte.": "Fast alternate picking (tremolo picking) on the low strings; bridge pickup.",

        // Reggae
        "limpo e seco": "clean and dry",
        "ataque curto e igual": "short, even attack",
        "chorus sutil": "subtle chorus",
        "eco no contratempo": "echo on the offbeat",
        "mola curta": "short spring",
        "Limpo, sem graves e com ataque curto para o contratempo, com um eco de fundo.": "Clean, with no lows and a short attack for the offbeat, plus a background echo.",
        "Acordes curtos no contratempo, abafados logo depois; captador do meio ou da ponte.": "Short chords on the offbeat, muted right after; middle or bridge pickup.",

        // Acústico
        "simulador de violão": "acoustic guitar simulator",
        "compressão leve como num violão gravado": "light compression like a recorded acoustic guitar",
        "sala de gravação": "recording room",
        "Som de violão simulado, com compressão leve e sala.": "Simulated acoustic guitar sound, with light compression and room.",
        "Use o captador do braço ou do meio e toque com dedos ou palheta leve; acordes cheios.": "Use the neck or middle pickup and play with your fingers or a light pick; full chords.",
    ]
}
