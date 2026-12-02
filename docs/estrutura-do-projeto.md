# Estrutura do projeto

Organização padronizada de pastas do `Huwag-in-Godot` separando cenas (`.tscn`), scripts (`.gd`), recursos (`assets/`), shaders, testes, build Windows e documentação.

## Árvore

```text
Huwag-in-Godot/
├── addons/                       # Plugins opcionais de editor (AsepriteWizard, better-terrain)
├── assets/
│   ├── audio/
│   │   ├── bgm/                  # 7 trilhas CC-BY 4.0 (Kevin MacLeod / Incompetech)
│   │   └── generated/            # 34 recursos AudioStreamWAV (.res) pré-assados via GDScript
│   ├── characters/               # Retratos 96×96 (portraits/) e pacotes individuais
│   ├── enemies/                  # Spritesheets base de Santelmo (santelmo.png)
│   ├── fonts/                    # OMORI_GAME_PTBR.ttf, OMORI_GAME2_PTBR.ttf e omori_dialogue_font.tres
│   ├── props/                    # Adereços da clareira (blue_egg_nest.png)
│   ├── sprites/                  # Rigs pixel art 16-bit (huwag_v3, NPCs lote 1/2/3, Pusa, espelhos)
│   ├── third_party/              # Pacotes externos 16×16 curados e usados nos tilesets v2/retro
│   ├── tilesets/                 # Atlases e TileSets (.tres): retro/ (legado) e v2/ (normal, distorted, act3)
│   ├── ui/                       # Ícone oficial HWG (huwag_icon.png / .ico) e arte de capa/UI
│   ├── vfx/                      # Spritesheets pixel-art (pixelfx) e SpriteFrames .tres
│   └── _archive/                 # Pacotes fora de padrão ignorados via .gdignore
├── build/
│   └── windows/Huwag.exe         # Executável Windows x86_64 empacotado via Git LFS
├── docs/                         # Continuidade, direção de arte, fichas, decisões, licenças e estrutura
│   ├── decisions/                # Registros de decisões de design (ADRs)
│   ├── logs/                     # Artefatos locais de execução (ignorados pelo Git)
│   └── screenshots/              # Capturas atuais da engine usadas no README (com .gdignore)
├── scenes/                       # Apenas arquivos .tscn organizados por domínio
│   ├── characters/               # Player.tscn, huwag.tscn, NpcEntity.tscn, aquatic_creature.tscn
│   ├── components/               # RotateTowardsMouse.tscn, ForestRock.tscn, ForestTree/Bush/Coconut...
│   ├── enemies/                  # santelmo.tscn
│   ├── levels/                   # RoomHuwag, StreetPreview, FireStation, forest_trail, forest_clearing, vhs_memory_minigame (+ aliases)
│   ├── main/                     # Main.tscn
│   ├── menu/                     # TitleScreen.tscn, EndingCredits.tscn
│   └── ui/                       # DialogueBox.tscn, pause_menu.tscn, save_load_panel.tscn, game_over_ui.tscn
├── scripts/                      # Todos os scripts .gd do projeto organizados por domínio
│   ├── audio/                    # combat_sfx.gd
│   ├── autoload/                 # audio_manager.gd, game_state.gd
│   ├── characters/               # player.gd, npc_entity.gd, aquatic_creature.gd
│   ├── components/               # interactable.gd, rotate_towards_mouse.gd, forest_prop.gd, watching_eye.gd, corrupted_eye_swarm.gd
│   ├── dialogue/                 # character_profiles.gd
│   ├── enemies/                  # santelmo.gd
│   ├── levels/                   # retro_level_helpers.gd, v2_tile_catalog.gd, atmosphere_rig.gd e scripts de cada nível
│   ├── main/                     # main.gd
│   ├── menu/                     # title_screen.gd, ending_credits.gd
│   ├── tools/                    # Geradores offline de tilesets, retratos, áudio pré-assado e ícone HWG
│   ├── ui/                       # dialogue_box.gd, huwag_ui_theme.gd, pause_menu.gd, save_load_panel.gd, game_over_ui.gd, guardian_combat_minigame.gd
│   └── vfx/                      # vfx_library.gd
├── shaders/                      # 8 shaders 2D (perception_filter, title_diorama_compositor, canopy_proximity, fog_drift...)
├── tests/                        # Suítes headless (test_*.gd) e capturadores GPU (capture_*.gd)
├── tools/external/               # Submódulos auxiliares fora do runtime (godogen, pixel-art-fixer c/ .gdignore)
├── AGENTS.md
├── .gitattributes                # Normalização LF, binários e rastreamento Git LFS de build/windows/*.exe
├── .gitignore
├── export_presets.cfg            # Preset Windows Desktop (x86_64, PCK e ícone HWG embutidos)
├── project.godot
└── README.md
```

## Convenções

- **Separação estrita `scenes/` vs `scripts/`:** todas as cenas `.tscn` ficam em `scenes/<domínio>/` e todo código `.gd` vive no espelho `scripts/<domínio>/`.
- **Assets autorais** ficam fora de `third_party/` e usam `snake_case`.
- **Pacotes externos** ficam em `assets/third_party/<nome original>/` para preservar a proveniência e licenças.
- **Cenas** seguem `PascalCase.tscn` (mantendo aliases `ForestCorridor.tscn` e `ForestClearing.tscn` para compatibilidade de saves); scripts seguem `snake_case.gd`.
- **Estado narrativo e saves multi-slot (`user://saves/slot_{1..3}.json` + `.png`)** vivem no autoload `GameState`, nunca na UI.
- **Comunicação entre cena e UI** acontece por sinais (`request_level_change`, `request_dialogue`, `conflict_triggered`, `minigame_finished`).
- **Caminhos de recurso** usam `res://` relativos à raiz do projeto.
- **Screenshots e ferramentas externas** (`docs/screenshots/`, `tools/external/`, `assets/_archive/`) usam `.gdignore` para não entrar no `.pck` exportado do Godot.

## Fluxo de cenas

```text
TitleScreen.tscn (Diorama Dual-SubViewport · Slots · Opções · Créditos)
└── (Novo Jogo / Carregar Jogo)
    └── Main.tscn (HUD Corações + Estamina · Pause ESC · Controles F1 · DialogueBox · DefeatOverlay)
        └── LevelContainer
            ├── RoomHuwag.tscn
            ├── StreetPreview.tscn       (1792×560 · Agdangan v2)
            ├── FireStation.tscn         (960×640 · Quartel BFP)
            ├── vhs_memory_minigame.tscn (640×360 · Memória 2025)
            ├── forest_trail.tscn        (2560×768 · 16 Santelmos em 3 escalas; alias: ForestCorridor.tscn)
            └── forest_clearing.tscn     (960×576 · Guardiã + GuardianCombatMinigame; alias: ForestClearing.tscn)
EndingCredits.tscn
```

`scripts/main/main.gd` instancia o nível atual, conecta `request_level_change` e `request_dialogue`, gerencia `PauseMenu` (`ESC`), `ControlsModal` (`F1`), `DefeatOverlay` (`game_over_ui.tscn`) e mantém o HUD de corações/estamina e enxames de olhos em `CanvasLayer`.

## Pipeline de percepção

`GameState.perception_mode` controla o shader `shaders/perception_filter.gdshader` e a troca automática de camadas `v2` (`normal`, `distorted`, `act3`):

| Modo | Uniforme | Efeito |
| :--- | :--- | :--- |
| `FILTERED_MORNING` | `afternoon_mix = 0`, `unfiltered_mix = 0` | Paleta matinal com saturação controlada. |
| `FILTERED_AFTERNOON` | `afternoon_mix = 1`, `unfiltered_mix = 0` | Banho âmbar vespertino e sombras arroxeadas. |
| `UNFILTERED_ACT3` | `afternoon_mix = 0`, `unfiltered_mix = 1` | Dessaturação, contraste árido e vinheta fria. |

Em paralelo, a escolha de dose maior no Ato 2 (`GameState.is_higher_dose()` / sinal `higher_dose_changed`) ativa realidade distorcida (tilesets `distorted`, NPCs com retratos cadavéricos, `WatchingEye` no cenário e bordas da tela, interferência VHS contínua e confrontos hostis via `conflict_choices` / `NpcEntity.turn_hostile()`).
