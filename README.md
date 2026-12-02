<div align="center">

<img src="assets/ui/huwag_icon.png" alt="Ícone Oficial HUWAG (Monograma HWG)" width="88" />

<h1>HUWAG</h1>
<p><strong><em>Ang Katotohanan sa Likod ng Usok</em> — Terror Psicológico 2D em Godot 4</strong></p>

<img src="docs/screenshots/menu_inicial_capa.png" alt="HUWAG — Tela Inicial em Engine 16-bit" width="780" />

<br/><br/>

![Engine](https://img.shields.io/badge/Godot-4.7.2-478CBF?style=for-the-badge&logo=godotengine&logoColor=white)
![Language](https://img.shields.io/badge/GDScript-100%25%20Nativo-355570?style=for-the-badge)
![Render](https://img.shields.io/badge/Pixel--Art-640%C3%97360%20Nearest-1F2430?style=for-the-badge)
![Audio](https://img.shields.io/badge/%C3%81udio-CC--BY%204.0%20%2B%20PCM%2016--bit-A63A50?style=for-the-badge)
![Build](https://img.shields.io/badge/Windows%20x86__64-Huwag.exe%20(Git%20LFS)-2B2D42?style=for-the-badge)

<p>
  <a href="#sobre-o-jogo">Sobre</a> •
  <a href="#galeria">Galeria</a> •
  <a href="#funcionalidades-principais">Funcionalidades</a> •
  <a href="#fluxo-dos-atos-e-cenas">Fluxo dos Atos</a> •
  <a href="#controles-e-atalhos">Controles</a> •
  <a href="#estrutura-do-projeto">Estrutura</a> •
  <a href="#como-executar-exportar-e-testar">Executar &amp; Exportar</a>
</p>

</div>

---

## Sobre o Jogo

**Huwag** é um jogo narrativo de terror psicológico top-down ambientado na cidade costeira de **Agdangan (Quezon, Filipinas)**. Você controla **Huwag Matitiis**, um bombeiro do **BFP (*Bureau of Fire Protection*)** que depende de comprimidos diários para conter o trauma de um incêndio ocorrido em 2025 em uma antiga fábrica local.

Estruturado em **3 Atos**, o jogo alterna rotina comunitária, patrulha, investigação na floresta e ruptura psicológica:
- **Ato I — Manhã e Tarde Filtradas:** o cotidiano em Agdangan parece estável sob o filtro químico da medicação.
- **Ato II — Distorção e Dose Maior:** o jogador decide se aumenta ou não a dosagem dos comprimidos; a dose elevada fragmenta o mundo em estética surreal (*tilesets* `v2` alterados, olhos observadores nas paredes e bordas da tela, interferência VHS contínua e confrontos hostis com moradores).
- **Ato III — Realidade Sem Filtro:** o efeito cessa; a fita VHS do incêndio de 2025 revela a verdade silenciada, e Agdangan se mostra em cinza e silêncio até o confronto final diante do reflexo na lagoa.

> **Identidade Visual & Interface:** Construído em pixel art `16×16` (`tilesets/v2`) com **resolução base `640×360`**, janela padrão `1280×720` (`canvas_items`), amostragem `Nearest` pixel-perfect e interface no padrão **Omori puro** (`#000000` sólido + borda `#FFFFFF` nítida) utilizando as fontes vetoriais PT-BR `OMORI_GAME_PTBR.ttf` e `OMORI_GAME2_PTBR.ttf`.

---

## Galeria

<div align="center">

| Quarto de Huwag (Ato I) | Avenida de Agdangan (Ato I — Dia) |
| :---: | :---: |
| <img src="docs/screenshots/ato1_quarto_huwag.png" alt="Quarto de Huwag" width="440" /> | <img src="docs/screenshots/ato1_rua_agdangan.png" alt="Avenida de Agdangan" width="440" /> |
| *Interior retrô `v2` com HUD de 3 corações + estamina, ventilador e Pusa.* | *Rua costeira (`1792×560`) com fiação aérea, píer, sari-sari e moradores.* |

| Quartel BFP &amp; Diálogo *Omori* | Agdangan no Ato II — Dose Alta Distorcida |
| :---: | :---: |
| <img src="docs/screenshots/ato1_quartel_bfp.png" alt="Quartel BFP com Cap. Reyes" width="440" /> | <img src="docs/screenshots/ato2_rua_dose_alta.png" alt="Agdangan Ato 2 Dose Alta" width="440" /> |
| *Quartel BFP (`960×640`) com caixa `#000000`/`#FFFFFF` e retratos `96×96`.* | *Tileset `distorted`, enxames de olhos `WatchingEye` e shader VHS.* |

| Trilha da Floresta &amp; Santelmos | Clareira da Lagoa &amp; Selo dos Santelmos |
| :---: | :---: |
| <img src="docs/screenshots/ato1_trilha_santelmo.png" alt="Trilha com Santelmo" width="440" /> | <img src="docs/screenshots/ato1_clareira_boss.png" alt="Clareira da Lagoa" width="440" /> |
| *Labirinto `2560×768` com copas reativas por proximidade e `16` Santelmos em 3 escalas.* | *Santuário `960×576` com barreira de fogo, Guardiã da Lagoa e ninho de ovos azuis.* |

| Combate da Guardiã — Minigame de Aparar | Minigame VHS — Incêndio de 2025 (Ato III) |
| :---: | :---: |
| <img src="docs/screenshots/ato1_guardia_minigame.png" alt="Minigame de Aparar da Guardiã" width="440" /> | <img src="docs/screenshots/ato3_minigame_vhs_trauma.png" alt="Minigame VHS de Trauma" width="440" /> |
| *Barra rítmica estilo Undertale/Omori contra investidas aquáticas em 3 fases.* | *Labirinto monocromático em fita VHS com chamas telegrafadas e 4 fragmentos.* |

| Agdangan Sem Filtro (Ato III) | Conclusão &amp; Créditos Finais (Ato III) |
| :---: | :---: |
| <img src="docs/screenshots/ato3_rua_sem_filtro.png" alt="Rua sem filtro Ato 3" width="440" /> | <img src="docs/screenshots/final_creditos_ato3.png" alt="Créditos Finais Ato 3" width="440" /> |
| *Dessaturação completa após o fim do efeito químico dos comprimidos.* | *Tela de encerramento dinâmica conforme escolhas e rota concluída.* |

</div>

---

## Funcionalidades Principais

### 1. Capa Viva 16-Bit em Engine (`TitleScreen` Dual-SubViewport)
- **Diorama em tempo real (`scenes/menu/TitleScreen.tscn` + `shaders/title_diorama_compositor.gdshader`):** renderiza simultaneamente `SurfaceWorldViewport` (Agdangan em dithering Bayer 4×4, postes iluminados com `PointLight2D`, vegetação em 2 planos, cabos aéreos, névoa baixa e fumaça distante na igreja) e `TruthWorldViewport` (*A Verdade por Trás da Fumaça* com igreja em chamas, 3 capacetes BFP, Huwag em uniforme BFP e olhos submersos).
- **Reflexo que "Mente" &amp; Segredos Interativos:**
  - Cliques na água expandem até `8` **máscaras radiais temporárias (`2,65s`)** revelando o reflexo oculto de `TruthWorldViewport`.
  - Clicar nos postes provoca **apagão com faíscas**, deixando os **olhos amarelos de Pusa** brilhando no escuro e abrindo `3` pares de `WatchingEye` rastreando o cursor até as lâmpadas religarem piscando.
  - Micro-interações em **Pusa** (miado + olhar para a água) e **Huwag** (chiado de rádio BFP), tracking VHS manual (`Scroll` / `Q` / `E`), dissociação exclusiva do reflexo d'água após `~12s` sem input e reatividade automática ao Ato/horário do último save.

### 2. Percepção Química, Relógio &amp; Mundo Tri-Estágio (`v2`)
- **8 Shaders Nativos (`shaders/`):** `perception_filter.gdshader`, `title_diorama_compositor.gdshader`, `canopy_proximity.gdshader`, `fog_drift.gdshader`, `npc_distortion.gdshader`, `wind_sway.gdshader`, `vhs_glitch_tear.gdshader` e `title_cover_fx.gdshader`.
- **Tilesets `v2` (`16×16`):** conjuntos completos para floresta (`forest_v2_*`), cidade (`agdangan_town_v2_*`) e interiores (`interiors_v2_*`) com troca automática entre `normal`, `distorted` e `act3`.
- **Relógio Diário &amp; Exaustão:** avanço contínuo entre manhã (`06:30+`), tarde e noite com recolhimento noturno (`23:00`).
- **Escolha de Dose (`006b_Dose_maior_pilulas`):** optar pela dose alta no Ato II ativa o mundo distorcido, enxames de `WatchingEye` (`CorruptedEyeSwarm`) no cenário e bordas da tela, falas alteradas e o espectro `NPC_Vulto_Bosque` na floresta.

### 3. UI Padrão *Omori*, Retratos `96×96` &amp; Escalonamento Hostil
- **Caixa de Diálogo &amp; Menus (`HuwagUiTheme`):** caixas `#000000` sólidas com borda `#FFFFFF` e cursor mãozinha animado (`DialogueBox`, `PauseMenu`, `SaveLoadPanel`, `GameOverUI`), utilizando fontes TrueType PT-BR sem fallback desalinhado (`OMORI_GAME_PTBR.ttf` e `OMORI_GAME2_PTBR.ttf`).
- **17 Perfis Visuais (`scripts/dialogue/character_profiles.gd`):** retratos `96×96` RGBA8 pixel-perfect — **Huwag** com **8 expressões** em traje Casual e BFP (`neutral`, `uneasy_smile`, `worried`, `angry`, `surprised`, `scared`, `unfiltered`, `distorted`), **Pusa**, moradores/equipe BFP/entidades (todos com variantes `distorted` cadavéricas) e **Rádio VHS**.
- **Consequência em Diálogos (`conflict_choices`):** respostas agressivas sob dose alta encerram o diálogo em combate (`NpcEntity.turn_hostile()`).

### 4. Combate Top-Down, 16 Santelmos &amp; Guardiã da Lagoa
- **Movimentação &amp; Mira pelo Cursor (`player.gd` + `rotate_towards_mouse.gd`):** 8 direções (`huwag_v3` Casual/BFP), corrida, esquiva (`Z`/`L`) consumindo estamina, agachamento, salto e mira pelo cursor.
- **Machado BFP (`120°`, alcance `44 px`, `25` dano)**, **Habilidade de Água (`110°`, alcance `64 px`, `35` dano crítico em fogo)** e **Cápsula Calmante (`H` / `C`, `+35 HP`)**.
- **16 Santelmos em 3 Escalas (`forest_trail.tscn`):** variantes **Laranja/Brasa** (`ember`), **Carmesim** (`crimson`, investida + leque de 3 brasas) e **Violeta-Branco** (`alpha`, anel de fogo em área). Purificar ao menos **8 de 16** rompe a barreira ígnea da Clareira.
- **Guardiã da Lagoa (`forest_clearing.tscn`):** persuasão diplomática em **3 etapas** (com paciência limite) ou luta desafiadora (`~320 HP`) em **3 fases**, intercalada pelo **Minigame de Aparar (`GuardianCombatMinigame`)** estilo *Undertale/Omori*.

### 5. Áudio Híbrido (Trilha CC-BY 4.0 + 34 Recursos PCM Pré-Assados)
- **Trilha Sonora (`assets/audio/bgm/`):** 7 músicas de **Kevin MacLeod (`incompetech.com`)** sob licença **CC-BY 4.0** (*Morning*, *Dark Fog*, *Comfortable Mystery 2*, *Giant Wyrm*, *Tempting Secrets*, *Study and Relax*, *Evening Melodrama*) com transição adaptativa sem cortes entre manhã/tarde e queda para a noite. Créditos acessíveis direto pelo menu inicial (`CRÉDITOS`).
- **Efeitos e Ambiências (`assets/audio/generated/*.res`):** **34 recursos `AudioStreamWAV` (PCM 16-bit `22.050 Hz`)** pré-assados via `bake_procedural_audio.gd` (incluindo passos, golpes de machado, jato d'água, rugidos da Guardiã, glitches VHS e miados normal/distorcido de Pusa), mantendo fallback de síntese em memória em `AudioManager` e `CombatSfx`.

### 6. Pausa `ESC`, 3 Slots com Thumbnail, Checkpoints &amp; Build Windows
- **Pausa (`ESC`) vs Controles (`F1`):** menu de pausa completo pausando a `SceneTree`, com **Continuar**, **Salvar**, **Carregar**, **Opções** e **Menu Principal**.
- **Saves Multi-Slot (`user://saves/slot_{1..3}.json` + `.png`):** 3 slots persistidos com miniatura de tela (`SaveLoadPanel`), além de atalhos rápidos (`F5`/`F9`).
- **Derrota &amp; Checkpoint (`game_over_ui.tscn`):** overlay de derrota retornando diretamente ao último checkpoint seguro ou ao menu inicial.
- **Empacotamento Oficial Windows (`Huwag.exe`):** ícone autoral **Monograma `HWG`** (`huwag_icon.png` + `huwag_icon.ico` em `16..256 px`), metadados PE configurados em `export_presets.cfg` e binário standalone `build/windows/Huwag.exe` disponível via **Git LFS**.

---

## Fluxo dos Atos e Cenas

```mermaid
flowchart LR
    TS["TitleScreen.tscn<br/>(Diorama Vivo · 3 Slots · Opções · Créditos)"] -->|"Novo Jogo / Carregar"| MAIN["Main.tscn<br/>(HUD Corações · Pause ESC · DialogueBox)"]
    MAIN --> ROOM["RoomHuwag.tscn<br/>(Quarto · Cama · Pusa · Dose Ato II)"]
    ROOM <-->|"Porta Leste"| STREET["StreetPreview.tscn<br/>(Agdangan v2 · 1792×560)"]
    STREET <-->|"Entrada BFP"| STATION["FireStation.tscn<br/>(Quartel Multi-Ala · 960×640)"]
    STREET <-->|"Saída Leste"| TRAIL["forest_trail.tscn<br/>(Trilha · 16 Santelmos · 2560×768)"]
    TRAIL <-->|"Barreira (8/16)"| CLEARING["forest_clearing.tscn<br/>(Clareira · Guardiã + Minigame Aparar · 960×576)"]
    ROOM -->|"Pesadelo Ato III"| VHS["vhs_memory_minigame.tscn<br/>(Memória 2025 · 4 Fragmentos)"]
    VHS -->|"Despertar Ato III"| ROOM
    CLEARING -->|"Reflexo Final Ato III"| CREDITS["EndingCredits.tscn<br/>(Créditos e Desfecho Dinâmico)"]
```

---

## Controles e Atalhos

| Categoria | Ação | Tecla / Entrada |
| :--- | :--- | :--- |
| **Exploração** | Mover (8 direções) | `W` `A` `S` `D` ou `Setas` |
| | Correr | `Shift` |
| | Esquivar (consome Estamina) | `Z` / `L` |
| | Agachar / Pular | `Ctrl` / `X` • `V` / `Alt` |
| | Interagir / Avançar diálogo | `E` / `Enter` |
| | Alternar traje (Casual ↔ BFP) | `U` |
| **Combate** | Mira direcional | Cursor do Mouse (ou direção do movimento) |
| | Golpe de Machado BFP (`25` dano) | `J` / `Espaço` / `Botão Esquerdo do Mouse` |
| | Habilidade de Água (`35` dano) | `K` / `Q` / `Botão Direito do Mouse` |
| | Aparar no minigame da Guardiã | `Espaço` / `E` / `Clique` |
| | Usar Cápsula Calmante (`+35 HP`) | `H` / `C` |
| **Menus &amp; Capa** | Pausar (Continuar, Salvar, Carregar, Opções) | `Esc` |
| | Lista de Controles &amp; Troca de Traje | `F1` (`M` no modal volta ao menu) |
| | Salvar / Carregar rápido | `F5` / `F9` |
| | Alternar Percepção Visual | `Tab` |
| | Alternar Tela Cheia | `F11` ou `Alt + Enter` |
| | Ciclar Atos (apenas build debug no editor) | `F10` |
| | Tracking VHS na Tela Inicial | `Scroll` / `Q` / `E` |

---

## Estrutura do Projeto

O repositório separa cenas (`.tscn` em `scenes/`), scripts (`.gd` em `scripts/`), recursos (`assets/`), shaders e testes automatizados, com `tools/external/` isolado do Godot via `.gdignore`:

```text
Huwag-in-Godot/
├── addons/                       # Plugins opcionais de editor (AsepriteWizard, better-terrain)
├── assets/
│   ├── audio/
│   │   ├── bgm/                  # 7 trilhas CC-BY 4.0 (Kevin MacLeod / Incompetech)
│   │   └── generated/            # 34 SFX e ambiências AudioStreamWAV (.res) pré-assadas
│   ├── characters/               # Retratos 96×96 (portraits/) e pacotes por personagem
│   ├── enemies/                  # Spritesheets base de Santelmo
│   ├── fonts/                    # OMORI_GAME_PTBR.ttf, OMORI_GAME2_PTBR.ttf e omori_dialogue_font.tres
│   ├── props/                    # Ninho de ovos azuis (blue_egg_nest.png)
│   ├── sprites/                  # Rigs modulares pixel art (huwag_v3, NPCs lote1/2/3, Pusa, portraits espelho)
│   ├── third_party/              # Pacotes externos 16×16 curados (ver docs/recursos-e-licencas.md)
│   ├── tilesets/                 # Atlases e TileSets (.tres): retro/ (legado) e v2/ (normal, distorted, act3)
│   ├── ui/                       # Ícone oficial HWG (huwag_icon.png / .ico) e arte de UI
│   └── vfx/                      # Spritesheets e SpriteFrames .tres pixel-art (pixelfx)
├── build/
│   └── windows/Huwag.exe         # Executável standalone Windows x86_64 via Git LFS (PCK + ícone embutidos)
├── docs/                         # Continuidade, direção de arte, fichas, decisões, licenças e screenshots
├── scenes/                       # Apenas arquivos .tscn organizados por domínio
│   ├── characters/               # Player.tscn, huwag.tscn, NpcEntity.tscn, aquatic_creature.tscn
│   ├── components/               # RotateTowardsMouse.tscn, ForestRock.tscn, ForestTree/Bush/Coconut...
│   ├── enemies/                  # santelmo.tscn
│   ├── levels/                   # RoomHuwag, StreetPreview, FireStation, forest_trail, forest_clearing, vhs_memory_minigame
│   ├── main/                     # Main.tscn
│   ├── menu/                     # TitleScreen.tscn, EndingCredits.tscn
│   └── ui/                       # DialogueBox.tscn, pause_menu.tscn, save_load_panel.tscn, game_over_ui.tscn
├── scripts/                      # Código GDScript espelhando scenes/ + ferramentas em scripts/tools/
│   ├── audio/                    # combat_sfx.gd
│   ├── autoload/                 # audio_manager.gd, game_state.gd
│   ├── characters/               # player.gd, npc_entity.gd, aquatic_creature.gd
│   ├── components/               # interactable.gd, rotate_towards_mouse.gd, forest_prop.gd, watching_eye.gd, corrupted_eye_swarm.gd
│   ├── dialogue/                 # character_profiles.gd
│   ├── enemies/                  # santelmo.gd
│   ├── levels/                   # retro_level_helpers.gd, v2_tile_catalog.gd, atmosphere_rig.gd + níveis
│   ├── main/                     # main.gd
│   ├── menu/                     # title_screen.gd, ending_credits.gd
│   ├── tools/                    # bake_procedural_audio.gd, generate_app_icon.gd, build_v2_world_tilesets.gd, rigs...
│   ├── ui/                       # dialogue_box.gd, huwag_ui_theme.gd, pause_menu.gd, save_load_panel.gd, game_over_ui.gd, guardian_combat_minigame.gd
│   └── vfx/                      # vfx_library.gd
├── shaders/                      # 8 shaders pixel-art/VHS (perception_filter, title_diorama_compositor, fog_drift, canopy_proximity...)
├── tests/                        # Suítes automatizadas headless (test_*.gd) e scripts de captura GPU
├── tools/external/               # Submódulos auxiliares com .gdignore (godogen, pixel-art-fixer)
├── AGENTS.md                     # Regras de continuidade narrativa e desenvolvimento
├── export_presets.cfg            # Preset Windows Desktop (x86_64, embed_pck, ícone HWG)
└── project.godot                 # Configuração Godot 4.7 (viewport 640×360, GL Compatibility, ícone HWG)
```

---

## Como Executar, Exportar e Testar

### 1. Jogar o Executável Windows (`Huwag.exe`)
O binário standalone [`build/windows/Huwag.exe`](build/windows/Huwag.exe) (com `.pck` e ícone `HWG` embutidos) está versionado via **Git LFS**:
- **Via navegador:** abra [`build/windows/Huwag.exe`](build/windows/Huwag.exe) no GitHub e clique em **View raw** / **Download** para baixar e executar direto no Windows 64-bit.
- **Via Git + LFS:**
  ```bash
  git lfs install
  git clone https://github.com/kerlisonz/Huwag-in-Godot.git
  cd Huwag-in-Godot
  git lfs pull
  ```

### 2. Abrir no Editor ou Exportar pelo Godot 4.7.2+
- **Requisitos:** **Godot Engine 4.7.2+** (Standard / GDScript) e, para exportar binários, os *Export Templates* oficiais `4.7.2.stable`.
- **Rodar no editor:** abra `project.godot` no Godot e pressione **F5** para iniciar pela `TitleScreen.tscn`.
- **Exportar release Windows via CLI:**
  ```powershell
  & "Godot.exe" --headless --path . --export-release "Windows Desktop" "build/windows/Huwag.exe"
  ```

### 3. Rodar a Suíte de Testes Automatizados (Headless)
Todas as verificações em `tests/test_*.gd` podem ser executadas em modo headless via CLI:

```powershell
$godot = "Godot.exe"
Get-ChildItem -Path tests -Filter "test_*.gd" | ForEach-Object {
    Write-Host ">>> $($_.Name)"
    & $godot --headless --path . --script "res://tests/$($_.Name)"
    if ($LASTEXITCODE -ne 0) { throw "Falha em $($_.Name)" }
}
```

<details>
<summary><strong>Principais suítes de teste em <code>tests/</code></strong></summary>

- `test_interactive_title_cover.gd` — diorama dual-viewport, máscaras radiais na água, apagão nos postes, olhos de Pusa, tracking VHS e ociosidade de 12s.
- `test_window_settings.gd` — opções da `TitleScreen` (tela cheia, redução de clarões, VHS e sliders de áudio).
- `test_overhaul_9_pillars.gd` — validação integrada dos 9 pilares (UI *Omori*, fontes PT-BR, trilha adaptativa, combate/machado, humanoides e modo corrompido).
- `test_full_acts_flow.gd` — fluxo integral Atos I → II → III, minigame VHS e créditos finais.
- `test_forest_overhaul.gd`, `test_forest_santelmo.gd`, `test_forest_props_collision.gd` &amp; `test_clearing_interaction_and_room.gd` — 16 Santelmos em 3 escalas, barreira (8/16), persuasão em 3 etapas da Guardiã e minigame de aparar.
- `test_save_load_flow.gd` &amp; `test_defeat_and_checkpoint.gd` — 3 slots com thumbnail, persistência de switches/variáveis e restauração por checkpoint.
- `test_day_afternoon_night_bgm.gd` &amp; `test_audio_balance.gd` — trilha pastoral contínua manhã/tarde, transição noturna e equilíbrio dos 34 `.res`.
- `test_bugfixes_regression.gd`, `test_v2_tilesets_and_shaders.gd`, `test_pixelfx_vfx_integration.gd` &amp; `test_protagonist_combat_and_animations.gd` — regressões de cena, tilesets `v2`, shaders, VFX e animações de combate `huwag_v3`.

</details>

---

## Documentação e Licenças

Consulte o índice em [`docs/README.md`](docs/README.md):
- [`docs/continuidade-narrativa.md`](docs/continuidade-narrativa.md) — invariantes da história, switches e personagens.
- [`docs/direcao-de-arte.md`](docs/direcao-de-arte.md) — paletas, hierarquia artística e referências de Agdangan.
- [`docs/fichas-de-personagens.md`](docs/fichas-de-personagens.md) — inventário completo do elenco e referências visuais.
- [`docs/estrutura-do-projeto.md`](docs/estrutura-do-projeto.md) — árvore de pastas, convenções e pipeline técnico.
- [`docs/recursos-e-licencas.md`](docs/recursos-e-licencas.md) — proveniência e termos de licença de todos os assets, áudios CC-BY 4.0, fontes, shaders e ferramentas (incluindo seções `2.1` a `2.37`).
- [`docs/decisions/2026-12-01-floresta-santelmos-e-guardia.md`](docs/decisions/2026-12-01-floresta-santelmos-e-guardia.md) — registro de decisões de design da Floresta e Guardiã da Lagoa.
