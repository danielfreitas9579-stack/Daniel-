# Lendas do Chakra — versão Roblox

RPG de ação para vários jogadores, com o Capítulo 1 da história: Vila de Aokiri, Bosque das Sombras e Templo Abandonado, com o chefe **Varkun**.

## Abrir e jogar

1. Instale o **Roblox Studio** num computador (Windows ou Mac): <https://create.roblox.com>.
2. Baixe `LendasDoChakra.rbxl` e abra com dois cliques.
3. Aperte **Play** (F5).

## Controles

| Ação | Computador | Controle | Celular |
|---|---|---|---|
| Atacar | clique (segure para repetir) | R2 | ATACAR |
| Esquivar | Shift | B | ESQUIVA |
| Lâmina / Esfera / Pulso / Céu | Q / E / R / F | L1 / R1 / L2 / Y | botões redondos |
| Poções | 1 e 2 | setas ↑ ↓ | VIDA e CHAKRA |
| Falar | T | X | toque no aviso |
| Menu | M | | MENU |

## Editar a interface no Studio

Abra **StarterGui → Interface** na janela *Explorer*. Mude cores, textos, posições e fontes à vontade.

| Objeto | O que é |
|---|---|
| `Abertura` | tela de início; desmarque **Visible** para ver o resto enquanto edita e marque de novo no fim |
| `Minimapa` | mapa pequeno no canto; o desenho fica em `Janela.Plano` |
| `Status`, `Missao` | vida, chakra, XP, moedas e missão atual |
| `Acoes`, `Pocoes` | botões de combate |
| `Menu`, `Loja` | janelas (marque **Visible** para ver enquanto edita e desmarque no fim) |
| `Dialogo`, `Avisos`, `Titulo`, `Chefe` | falas, avisos, título grande e barra do chefe |

**Não mude os nomes dos objetos**: os scripts encontram cada um pelo nome.
A posição e a escala dos painéis principais são recalculadas para cada tela em `Cliente.Hud`, na função `Hud.layout`.

As construções estão em **Workspace → Mapa**, o relevo em **Workspace → Terrain** (edite com o *Terrain Editor*), os moradores em **Workspace → NPCs** e os inimigos em **ServerStorage → Modelos**.
Dano, preços, XP, missões e falas ficam em **ReplicatedStorage → Shared → GameData**.

## Publicar

1. No Studio: *File → Publish to Roblox*.
2. Para o progresso ser salvo nos testes do Studio: *Game Settings → Security → Enable Studio Access to API Services*. No jogo publicado, salva sem isso.
3. O jogo começa privado. Libere o acesso quando quiser, no Creator Dashboard.

## Sons

O jogo usa sons que já vêm com o Roblox e não tem música. Para usar as músicas de `LendasDoChakra/assets/audio`, envie os arquivos em *View → Asset Manager* e cole o `rbxassetid://` em `GameData.Sounds`.

## Para quem programa

`tools/build.luau` gera o `.rbxl` a partir de `src/` com o [Lune](https://github.com/lune-org/lune).
**Gerar de novo apaga o que foi editado no Studio.** Depois de começar a editar por lá, continue por lá.

```bash
lune run tools/build
```

O teste joga o capítulo inteiro numa imitação simples do motor. Ele não substitui testar no Studio.

```bash
lune run tests/simulacao
```

Este confere se dá para andar da vila até o templo e se nenhum inimigo nasce na água.

```bash
lune run tests/relevo
```

As texturas são os materiais do próprio Roblox (telha, madeira, pedra, reboco). O relevo é calculado em `tools/relief.luau`.

`default.project.json` serve só para o luau-lsp conferir os tipos.
