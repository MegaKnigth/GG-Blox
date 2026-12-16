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
| `GG-Blox.luau` | script principal (unificado) |
| `NET.lua` | lógica de rede / servidor |
| `Quoc.lua` | lógica de combate/missões |
| `Script-Teste.luau` | teste de integração com a UI |
| `BANANA.lua`, `Gold-Ui.luau`, `REDZ.lua` | scripts legados / referência |

> Observação: os scripts dependem da GG UI carregada pelo raw do gist. Sem acesso
> ao gist, a interface não carrega — isso é intencional.
