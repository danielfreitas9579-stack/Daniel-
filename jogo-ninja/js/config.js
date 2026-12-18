// =====================================================================
// config.js — TODOS os números de balanceamento do jogo ficam aqui.
// Para ajustar dificuldade, XP, dano etc., mexa só neste arquivo.
// =====================================================================

export const CFG = {
  version: 1,

  // Perfil inicial de todo jogador novo
  start: { level: 1, xp: 0, coins: 100 },

  // Progressão
  pointsPerLevel: 5,
  maxLevel: 100,
  // XP necessário para passar do nível L para L+1 (cresce a cada nível)
  // Nv1→2: 100 · Nv2→3: 282 · Nv3→4: 519 · Nv5→6: 1118 ...
  xpToNext: (lvl) => Math.floor(100 * Math.pow(lvl, 1.5)),

  // Jogador: valores base + quanto cada ponto de atributo soma
  player: {
    radius: 16,
    baseHp: 100,      hpPerVida: 15,      // Vida
    baseChakra: 50,   chakraPerPt: 10,    // Chakra
    baseDmg: 10,      dmgPerForca: 3,     // Força
    defK: 8,                              // Defesa: dano × 100/(100 + defesa×8)
    baseSpeed: 150,   speedPerPt: 6, maxSpeed: 280, // Velocidade (px/s)
    attackCd: 0.45,   attackRange: 56,
    jutsuCost: 15,    jutsuCd: 0.8,  jutsuSpeed: 520,
    chakraRegen: 3,   chakraRegenPerPt: 0.3, // por segundo
    hpRegenPct: 0.03, hpRegenDelay: 4,       // regenera 3%/s após 4 s sem combate
    deathCoinLoss: 0.05,                     // perde 5% das moedas ao morrer
  },

  // Inimigos (valores no nível 1; escalam com a distância da vila)
  enemies: {
    bandido: {
      name: 'Bandido da Névoa', hp: 40, dmg: 6, speed: 95, xp: 20,
      coins: [3, 8], radius: 16, aggro: 260, atkCd: 1.2, range: 30,
    },
    espirito: {
      name: 'Espírito Sombrio', hp: 28, dmg: 6, speed: 130, xp: 28,
      coins: [4, 10], radius: 14, aggro: 300, atkCd: 0.9, range: 28,
    },
  },
  enemyScale: { hp: 0.45, dmg: 0.3, xp: 0.5, coins: 0.3, levelEvery: 450 },
  spawn: { zones: 28, perZone: 3, respawn: 12, leash: 800 },

  // Mundo aberto
  world: {
    w: 3840, h: 3840, tile: 64, seed: 7, trees: 520,
    village: { x: 1920, y: 1920, r: 380 },
  },

  // Raio para interagir com o quadro de missões
  boardRange: 90,
  autosaveEvery: 10, // segundos
};
