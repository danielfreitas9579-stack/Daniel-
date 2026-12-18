# Névoa Azul — O Caminho do Ninja (Parte 1)

RPG ninja de mundo aberto que roda no navegador (celular ou PC) e pode virar app (PWA → Play Store).

## Estrutura
| Arquivo | Papel |
|---|---|
| `js/config.js` | Todos os números de balanceamento (XP, dano, vida, inimigos) |
| `js/stats.js` | Núcleo da progressão: perfil, XP, níveis, moedas, atributos — **toda validação fica aqui** |
| `js/save.js` | Salvamento em 3 espaços, com assinatura e cópia de segurança |
| `js/world.js` | Mapa (vila, floresta, rio, lago), colisão e desenho do cenário |
| `js/enemies.js` | Inimigos, nível por distância da vila, IA |
| `js/missions.js` | Missões do quadro da vila |
| `js/hud.js` | Interface (barras, janelas, avisos, minimapa) |
| `js/input.js` | Teclado, joystick e botões de toque |
| `js/sfx.js` | Sons gerados na hora |
| `js/main.js` | Junta tudo: menu, laço do jogo, combate, câmera |
| `manifest.json`, `sw.js`, `icons/` | Modo app (instalar e jogar offline) |

## Rodar no PC
```
cd jogo-ninja
python3 -m http.server 8000
```
Abra http://localhost:8000 (abrir o arquivo direto não funciona por causa dos módulos JS).

## Observação sobre segurança
Num jogo 100% local não existe servidor; o save é assinado e conferido (atributos + pontos precisam bater
com o nível), o que bloqueia edições simples. Proteção total contra trapaça só existe numa versão online com servidor.
