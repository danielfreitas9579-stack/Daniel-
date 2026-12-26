# Naruto Ultimate Soccer (jogo de fã)

Futebol 5 contra 5 visto de cima (2D, Canvas) com chutes especiais em cenas cinematográficas 3D (Three.js).
Projeto pessoal de fã, sem fins lucrativos e não oficial. Naruto e seus personagens pertencem aos seus donos,
então este jogo **não pode ser vendido nem publicado em loja**.

## Como jogar
- Abra `index.html` num servidor local (`python3 -m http.server`) ou pelo link do artifact.
- Joystick à esquerda (ou WASD/setas), botões CHUTE, PASSE, DRIBLE, CORRER e CHUTE FORTE (ou J, K, U, L/Shift, Espaço).
- Passes, dribles e roubadas enchem o chakra. Com o chakra cheio e a bola no pé, o CHUTE FORTE abre a cena 3D.

## Arquivos
- `js/match.js`: partida 2D (física da bola, IA de linha e goleiro, desenho do campo e dos jogadores).
- `js/cinematic3d.js`: cena 3D (estádio, personagens montados em código, efeitos de cada técnica, câmera).
- `js/data.js`: elenco, times e técnicas.
- `js/input.js`, `js/audio.js`, `js/main.js`: controles, sons sintetizados e fluxo das telas.
- `vendor/three.module.min.js`: Three.js r160 (licença MIT em `vendor/three-LICENSE.txt`).
