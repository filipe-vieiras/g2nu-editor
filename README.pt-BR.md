# G2Nu Editor

[English](README.md) · **Português (Brasil)**

Editor nativo para macOS (SwiftUI + CoreMIDI) da pedaleira **Zoom G2Nu / G2.1Nu**,
substituindo o Edit&Share 5.1 (app i386 de 2016, que não roda mais no macOS atual).

A pedaleira é *class compliant*: basta o cabo USB, sem driver.

> **Projeto independente e não oficial.** Não tem afiliação, apoio ou aprovação da Zoom Corporation.
> Zoom, G2Nu e G2.1Nu são marcas da Zoom Corporation; os nomes de pedaleira e de modelos de efeito aparecem
> só para indicar compatibilidade. O protocolo foi obtido por engenharia reversa para interoperabilidade.
> O app grava na memória da pedaleira: use por sua conta e risco (ele faz backup automático antes de gravar).

![Janela principal do G2Nu Editor, com a lista de patches e a cadeia de efeitos em forma de pedais](docs/images/editor-pt.png)

## O que faz

- Detecta a pedaleira (inclusive ao reconectar o cabo) e mostra firmware e patch atual.
- Lista os 100 patches de usuário (A0–J9) com nome e busca; clicar troca o patch na pedaleira.
- Edita em tempo real: liga/desliga de cada módulo, tipo de efeito e todos os knobs
  (COMP, EFX, ZNR, DRIVE, EQ, CAB, MOD, DELAY, REV), nível do patch, nome e pedal de expressão.
- Sincroniza nos dois sentidos: girar um knob na própria pedaleira atualiza a tela.
- **Gravar…** salva o patch num slot (com confirmação); **Reverter** descarta as alterações.
- Menu **Arquivo**: Abrir patch… (⌘O), Exportar patch atual… (⌘E) e Exportar backup dos 100 patches… (⇧⌘E), em JSON.
- **Backups automáticos** em `~/Library/Application Support/G2Nu Editor/Backups`: `originais.json`
  (primeira leitura da pedaleira, nunca substituído), `automaticos/` (a cada conexão e antes/depois de cada
  gravação ou restauração, só quando algo mudou; guarda as 60 mais recentes) e `fabrica.json`.
- **Restaurar patches de um backup…**: compara o backup com a pedaleira, marca os diferentes e regrava os escolhidos,
  conferindo cada um.
- **Voltar ao padrão de fábrica…**: assistente que guarda os patches, guia o ALL INITIALIZE da pedaleira, captura
  os patches de fábrica em `fabrica.json` e depois permite voltar patches avulsos ao padrão sem apagar os outros.
- **Ajuda** (⌘?) escrita a partir do manual da pedaleira (o manual oficial está no site da Zoom): primeiros passos, conceitos,
  edição, gravação, pedal de expressão, todos os efeitos, recursos que ficam só na pedaleira e solução de problemas.
- Para quem está começando: tela de boas-vindas no primeiro uso (Ajuda › Primeiros passos), faixa de dicas
  no editor (Ajuda › Mostrar dicas), descrição de cada efeito nos cartões, botão ⓘ com a explicação de cada knob
  e dica ao passar o mouse.

- **Pedal da Música** (⇧⌘M): cole o link de um clipe do YouTube e o nome da banda. O clipe toca no player oficial
  dentro do app, que escuta 45 s pelo áudio do Mac (Core Audio process tap, macOS 14.2+) e mede BPM, brilho,
  equilíbrio do EQ, saturação, ambiência e largura estéreo. O `LocalToneDesigner` junta isso ao estilo da banda
  (tabela embutida com centenas de artistas → 16 estilos, cada um com timbre-base) e monta o patch dos 9 módulos.
  Ele também cria um pedal com cores da capa do clipe e fonte, acabamento e grafismos do estilo, sem logotipos.
  Tudo roda localmente, sem API e sem custo. Os pedais ficam na área **Pedais de músicas**, abaixo da cadeia de
  efeitos, com 3 knobs próprios; o footswitch carrega o timbre na pedaleira (sem gravar) e **Gravar…** no cartão escolhe
  o nome e o patch A0–J9 que vai recebê-lo (com backup automático antes).

![Área Pedais de músicas, com pedais gerados a partir de clipes](docs/images/song-pedals-pt.png)

- **Português (Brasil) e inglês**: o app segue o idioma do macOS; para trocar, use **G2Nu Editor › Ajustes…** (⌘,).

Nada é gravado na memória da pedaleira sem você clicar em **Gravar…**.

## Baixar e instalar

1. Baixe `G2Nu-Editor.zip` na página [Releases](https://github.com/filipe-vieiras/g2nu-editor/releases/latest) e abra o arquivo.
2. Arraste **G2Nu Editor** para a pasta **Aplicativos**.
3. Na primeira vez, o macOS avisa que o desenvolvedor não foi verificado, porque o app não é assinado com
   uma conta paga da Apple. Clique em **Concluído**, abra **Ajustes do Sistema › Privacidade e Segurança**,
   role até o aviso sobre o G2Nu Editor e clique em **Abrir Mesmo Assim**.
4. Ligue a pedaleira no USB e abra o app.

Requer macOS 14 ou mais novo (a escuta do Pedal da Música, macOS 14.2+), num Mac com Apple Silicon.

## Compilar a partir do código

Só precisa das Command Line Tools (não precisa do Xcode):

```bash
./Tools/build_app.sh
```

```bash
open "build/G2Nu Editor.app"
```

Autoteste do protocolo, com dumps reais capturados da pedaleira:

```bash
swift run G2NuSelfTest
```

## Estrutura

| Caminho | Conteúdo |
|---|---|
| `Sources/G2NuKit/Protocol.swift` | Mensagens SysEx e parser |
| `Sources/G2NuKit/Patch.swift` | Layout de bits do patch, codificação 7-bit, CRC |
| `Sources/G2NuKit/MIDIConnection.swift` | CoreMIDI: conexão, envio, remontagem de SysEx |
| `Sources/G2NuKit/PatchFile.swift` | Formato JSON dos backups e comparação com a pedaleira |
| `Sources/G2NuKit/Catalog.generated.swift` | 83 tipos de efeito e parâmetros (gerado) |
| `Sources/G2NuKit/ToneAnalyzer.swift` | Análise de áudio (BPM, centroide, planicidade, bandas, decaimento, estéreo) |
| `Sources/G2NuKit/LocalToneDesigner.swift` | Estilos, tabela de bandas e regras que montam o timbre e o visual |
| `Sources/G2NuKit/ToneDesign.swift` | Formato do timbre/pedal e conversão em patch |
| `Sources/G2NuKit/Localization/` | Idiomas: `L("texto em português")` e as tabelas em inglês (`en+*.swift`) |
| `Sources/G2NuEditor/` | App SwiftUI (`YouTube`, `SystemAudioTap`, `SongPedal*`: Pedal da Música; `HelpView`, `Onboarding` e `EffectInfo`: textos de ajuda; `BackupStore` e `RestoreViews`: backups e restauração) |
| `Resources/` | Ícone do app (`AppIcon-1024.png` → `Tools/make_icns.sh` → `AppIcon.icns`). Feito a partir de uma foto da pedaleira, sem logotipos |
| `Tools/gen_catalog.py` | Gera o catálogo a partir dos `.zrc` do Edit&Share (que você precisa ter instalado; não acompanha este repositório) |

## Protocolo (engenharia reversa)

Levantado testando a pedaleira (firmware 1.10) e lendo os símbolos do binário do
Edit&Share. Cabeçalho: `F0 52 00 4C … F7` (Zoom = `52`, modelo G2Nu = `4C`).

| Envia | Resposta | Função |
|---|---|---|
| `50` / `51` | — | entra/sai do modo de edição (no modo, a pedaleira reporta mudanças) |
| `33` | `B0 00 01`, `B0 20 00`, `C0 nn` | patch atual |
| `29` | `28` + 47 bytes | lê o buffer de edição |
| `28` + 47 bytes | — | escreve o buffer de edição |
| `31 mm pp vl vh` | idem (vindo da pedaleira) | altera parâmetro `pp` do módulo `mm`, valor de 14 bits |
| `09 00 00 nn` | `08 00 00 nn 29 00` + 47 bytes + 5 de CRC | lê o patch `nn` sem trocar o atual |
| `07` | `06 64 00 29 00` | 100 patches × 41 bytes |
| `08 00 00 nn 29 00` + 47 bytes + 5 de CRC | `00 00` | grava o patch no slot `nn` (testado no aparelho) |

- **Empacotamento 7-bit**: a cada 7 bytes, um prefixo com os bits altos; o bit `6-j` vai para o byte `j`.
- **CRC**: `~crc32(41 bytes)`, em 5 grupos de 7 bits, LSB primeiro.
- **Patch (41 bytes)**: campos em sequência, LSB primeiro, na ordem `[módulo][param]`,
  com as larguras da tabela `bit_tbl_G2` (veja `PatchLayout`). O nome ocupa os bytes 32–39.
- **Módulos** (endereço `mm` do `0x31`): 1 COMP, 2 EFX, 3 ZNR, 4 DRIVE, 5 EQ, 6 CAB, 7 MOD,
  8 DELAY, 9 REV. Param 0 = liga/desliga, 1 = tipo, 2+ = knobs. Nível do patch = `0A 02`.
  Trocar o tipo faz a pedaleira resetar os knobs daquele módulo.
- O pedal de expressão (bits 213–241) não tem endereço `0x31` conhecido; o app o edita
  reescrevendo o buffer de edição inteiro (`0x28`).
- Os endereços `00 xx` e `0A 07` (tempo) não fazem parte do patch: provavelmente são
  configurações globais/ritmo.

## Limitações conhecidas

- Os bancos de preset (00–99) não podem ser lidos pelo USB: `09 00 bb nn` com `bb ≠ 0` ou `nn ≥ 100` responde
  `F0 52 00 4C 00 0A F7` (erro), e `B0 00 xx` não muda de banco. Por isso a volta ao padrão de fábrica usa o
  ALL INITIALIZE da própria pedaleira.

- O comando `32 01 00 00 nn …` (store do Edit&Share para outros modelos) é ignorado pela G2Nu;
  a gravação usa a mensagem `08`. O app relê o slot após gravar e avisa se não conferir.
- Valores de Time/Rate sincronizados ao tempo aparecem como "♩ sinc n" (a ordem das figuras musicais não foi mapeada).
- Faixas do pedal de expressão para alvos diferentes de VOLUME usam a unidade crua do parâmetro.
- Sem Xcode, os testes rodam como executável (`G2NuSelfTest`) e `@State` é substituído
  por `@LocalState` (o SDK do macOS 27 exige o plugin de macros do SwiftUI, que só vem com o Xcode).

## Traduções

O texto-fonte é português do Brasil. Os textos passam por `L("…")` e o inglês fica em
`Sources/G2NuKit/Localization/en+*.swift` (a chave é o texto em português). O `G2NuSelfTest` confere se todo
`L("…")` tem tradução e se os `%@`/`%ld` batem. Para testar sem mudar o idioma do sistema:
`G2NU_LANG=en "build/G2Nu Editor.app/Contents/MacOS/G2NuEditor"`.

## Licença

Código sob a [licença MIT](LICENSE). O manual, o software Edit&Share e as marcas Zoom, G2Nu e G2.1Nu pertencem à
Zoom Corporation e não fazem parte deste repositório.
