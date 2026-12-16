# GG-Blox

Scripts Luau. A biblioteca de interface **GG UI** não está mais neste repositório
(foi movida por segurança).

- **GG UI (código fechado):** gist secreto e cópia em repositório privado.
  Os scripts carregam a UI pelo raw do gist:
  `https://gist.githubusercontent.com/MegaKnigth/1f76db511f729ffbc7c25f8be5d35d72/raw/feb66f85aa370736b907918b3c66bf2aea435f5b/GG-Ui.luau`
- Não voltar a colocar `GG-Ui.luau` neste repo.

## Arquivos

| Arquivo | Descrição |
|---|---|
| `Galaxy Impact.luau` | **script unificado e estável (use este)** |
| `GG-Blox.luau` | script principal antigo (com blocos duplicados) |
| `NET.lua` | lógica de rede / servidor |
| `Quoc.lua` | lógica de combate/missões |
| `Script-Teste.luau` | teste de integração com a UI |
| `BANANA.lua`, `Gold-Ui.luau`, `REDZ.lua` | scripts legados / referência |

## Galaxy Impact.luau

Script único que substitui os anteriores. Corrige os quatro problemas relatados:

- **Não bater:** usa o caminho legítimo do jogo (`SendHitsToServer` / `CombatFramework`)
  antes dos remotes, com `tool:Activate()` e `RegisterAttack/Hit` como fallback.
- **Não pegar missão:** nome correto `BuggyQuest1`, confirmação pelo título da GUI
  com timeout de 3s e `AbandonQuest` quando a missão está errada.
- **Instabilidade sobre inimigos:** `CharacterAdded` mantém HRP/Hum atualizados,
  limpa os atributos `Locked/Travado` ao trocar de alvo e só puxa mobs cuja física
  o cliente controla (`isnetworkowner`), para a posição **atual** do jogador.
- **Voltar atrás nas ilhas:** um tween por vez com geração (tween cancelado não
  limpa o destino do novo) e `requestEntrance` no máximo uma vez por destino.

Anti-AFK com intervalo de 45s (não dispara em todo `Idled`). Sintaxe validada com
`luaparse` (Lua 5.1).

> Observação: os scripts dependem da GG UI carregada pelo raw do gist. Sem acesso
> ao gist, a interface não carrega — isso é intencional.
