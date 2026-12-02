# Assets

Arte, tipografia, áudio e pacotes visuais do projeto, separados entre conteúdo autoral e pacotes externos.

## Estrutura

| Pasta | Conteúdo |
| :--- | :--- |
| `audio/` | Trilhas musicais CC-BY 4.0 (`bgm/`) e `34` recursos `AudioStreamWAV` `.res` pré-assados (`generated/`). |
| `characters/` | Retratos `96×96` (`portraits/` — Huwag Casual/BFP 8 expressões, Pusa, elenco BFP/civil e variantes `distorted`) e pacotes individuais. |
| `enemies/` | Spritesheet pixel-art base de `santelmo.png`. |
| `fonts/` | Tipografia global PT-BR (`OMORI_GAME_PTBR.ttf`, `OMORI_GAME2_PTBR.ttf` e `omori_dialogue_font.tres`). |
| `props/` | Adereços de cenário (`blue_egg_nest.png`). |
| `sprites/` | Spritesheets modulares `16-bit` (`huwag_v3`, NPCs lotes 1–3, Pusa em `cats/`, criaturas e espelhos de retratos). |
| `third_party/` | Pacotes externos `16×16` curados e usados como base dos tilesets e adereços em runtime. Ver [`third_party/README.md`](third_party/README.md). |
| `_archive/` | Pacotes em escala incompatível (`32×32`/`64×64`) ou sobras não usadas (`oga_lpc_mixed_32x32`, `oga_16x16_jrpg_unselected`), ignorados via `.gdignore`. |
| `tilesets/retro/` | Atlases `16×16` legado (`normal` e `distorted`) e recursos `.tres` de `TileSet`. |
| `tilesets/v2/` | Atlases `16×16` atuais (`forest_v2`, `agdangan_town_v2`, `interiors_v2` em `normal`, `distorted` e `act3`) + `*_tileset.tres`. |
| `ui/` | Ícone oficial Monograma `HWG` (`huwag_icon.png` `256×256` + `huwag_icon.ico`) e ativos auxiliares de capa. |
| `vfx/` | Spritesheets pixel art e `SpriteFrames` `.tres` pré-renderizados via `pixelfx` (`Nearest Neighbor`). |

## Regras

- Todo asset novo precisa de origem e licença registradas em [`docs/recursos-e-licencas.md`](../docs/recursos-e-licencas.md).
- Não reutilizar assets RTP do RPG Maker MZ.
- Usar amostragem `Nearest` (`default_texture_filter = 0`) para preservar pixel art nítida.
- Nomes de arquivos autorais em `snake_case`, sem acentos e sem espaços.
