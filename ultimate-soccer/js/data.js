// Elenco e poderes (jogo de fã, não oficial, sem fins lucrativos).
// Cada personagem: cores do visual, estilo de cabelo, olhos, extras do modelo 3D,
// atributos de jogo e o poder usado no CHUTE FORTE.

export const CHARS = {
  naruto: {
    name: 'Naruto', power: 'rasengan',
    skin: '#f5cba7', hair: '#ffd23a', hairStyle: 'spiky', suit: '#ff7a12', suit2: '#ff7a12', trim: '#1b2a4a',
    eye: '#2b7bff', eyeType: 'normal', aura: '#ff8a1e', energy: '#4fc3ff',
    extras: { whiskers: true, band: 'forehead' }, speed: 1.02, shot: 1.08, control: 1.0,
  },
  sasuke: {
    name: 'Sasuke', power: 'chidori',
    skin: '#f1d0b5', hair: '#1a1d33', hairStyle: 'swept', suit: '#2b3a6b', suit2: '#e8e8f0', trim: '#7a5cff', top: '#e8e8f0', pants: '#2b3a6b',
    eye: '#d81e2c', eyeType: 'sharingan', aura: '#8f5bff', energy: '#7fd8ff',
    extras: { band: 'forehead' }, speed: 1.04, shot: 1.07, control: 1.06,
  },
  lee: {
    name: 'Rock Lee', power: 'konoha',
    skin: '#f3c9a5', hair: '#101014', hairStyle: 'bowl', suit: '#2f9a3a', suit2: '#2f9a3a', trim: '#ff8a1e',
    eye: '#101014', eyeType: 'round', aura: '#4dff6a', energy: '#c8ff7a',
    extras: { brows: true, band: 'waist' }, speed: 1.14, shot: 0.98, control: 0.98,
  },
  kakashi: {
    name: 'Kakashi', power: 'raikiri',
    skin: '#f1d0b5', hair: '#d9dde6', hairStyle: 'silver', suit: '#24305a', suit2: '#24305a', trim: '#5a7a4a',
    eye: '#2a2a33', eyeType: 'kakashi', aura: '#7fd8ff', energy: '#e8f6ff',
    extras: { mask: true, band: 'tilted', vest: '#5a7a4a' }, speed: 1.0, shot: 1.04, control: 1.1,
  },
  neji: {
    name: 'Neji', power: null, save: 'kaiten', keeper: true,
    skin: '#f3d6bd', hair: '#4a2e22', hairStyle: 'long', suit: '#e9e2d0', suit2: '#5a4a6a', trim: '#5a4a6a', top: '#e9e2d0', pants: '#3a3248',
    eye: '#e8e4f6', eyeType: 'byakugan', aura: '#bfe4ff', energy: '#ffffff',
    extras: { band: 'forehead' }, speed: 0.92, shot: 0.9, control: 1.0,
  },
  itachi: {
    name: 'Itachi', power: 'amaterasu',
    skin: '#f1d0b5', hair: '#14141c', hairStyle: 'pony', suit: '#15151c', suit2: '#15151c', trim: '#c4121e',
    eye: '#d81e2c', eyeType: 'sharingan', aura: '#c4121e', energy: '#120018',
    extras: { cloak: true, band: 'forehead', lines: true }, speed: 1.02, shot: 1.07, control: 1.08,
  },
  madara: {
    name: 'Madara', power: 'susanoo',
    skin: '#efcdb0', hair: '#121218', hairStyle: 'wild', suit: '#2a1c22', suit2: '#2a1c22', trim: '#b5121b',
    eye: '#d81e2c', eyeType: 'sharingan', aura: '#ff2a3a', energy: '#b04aff',
    extras: { armor: '#a0141c' }, speed: 0.98, shot: 1.15, control: 1.0,
  },
  gaara: {
    name: 'Gaara', power: 'areia',
    skin: '#f3d6bd', hair: '#c8331f', hairStyle: 'short', suit: '#6a2a24', suit2: '#6a2a24', trim: '#d9b77a',
    eye: '#5fd8c4', eyeType: 'gaara', aura: '#e0b060', energy: '#f2d48a',
    extras: { gourd: true, tattoo: true }, speed: 0.96, shot: 1.04, control: 1.08,
  },
  pain: {
    name: 'Pain', power: 'shinra',
    skin: '#f1d0b5', hair: '#ff7a2a', hairStyle: 'spiky', suit: '#15151c', suit2: '#15151c', trim: '#c4121e',
    eye: '#a98bd8', eyeType: 'rinnegan', aura: '#a070ff', energy: '#e8dcff',
    extras: { cloak: true, piercings: true, band: 'forehead' }, speed: 0.98, shot: 1.08, control: 1.02,
  },
  kisame: {
    name: 'Kisame', power: null, save: 'agua', keeper: true, big: true,
    skin: '#7fa8c8', hair: '#3a5a8a', hairStyle: 'spiky', suit: '#15151c', suit2: '#15151c', trim: '#c4121e',
    eye: '#f0f0f0', eyeType: 'small', aura: '#3aa8ff', energy: '#bfe8ff',
    extras: { cloak: true, band: 'forehead', gills: true }, speed: 0.88, shot: 0.95, control: 1.0,
  },
};

// Times. O primeiro da lista é o goleiro; depois 2 defensores e 2 atacantes.
export const TEAMS = {
  konoha: {
    name: 'Konoha', short: 'KON', color: '#ff7a12', alt: '#2b6bff',
    roster: ['neji', 'kakashi', 'lee', 'naruto', 'sasuke'],
  },
  akatsuki: {
    name: 'Akatsuki', short: 'AKA', color: '#c4121e', alt: '#f2f2f2',
    roster: ['kisame', 'gaara', 'pain', 'itachi', 'madara'],
  },
};

// Nome e texto de cada técnica (cena especial 3D).
export const POWERS = {
  // voz: texto em japonês (hiragana) para a voz do aparelho gritar o golpe
  rasengan: { label: 'RASENGAN GIGANTE', sub: 'Aura laranja · chakra azul em espiral', voice: 'おおだま らせんがん！', pt: 'Rasengan gigante!' },
  chidori: { label: 'CHIDORI', sub: 'Mil pássaros cantando na bola', voice: 'ちどり！', pt: 'Chidori!' },
  amaterasu: { label: 'AMATERASU', sub: 'Chamas negras que nunca se apagam', voice: 'あまてらす', pt: 'Amaterasu.' },
  susanoo: { label: 'IMPACTO DO SUSANOO', sub: 'Poder vermelho e roxo sem limites', voice: 'すさのお！', pt: 'Susanoo!' },
  konoha: { label: 'FURACÃO DA FOLHA', sub: 'Portões internos abertos!', voice: 'このは だいせんぷう！', pt: 'Furacão da Folha!' },
  areia: { label: 'CAIXÃO DE AREIA', sub: 'A areia gira e esmaga', voice: 'さばくきゅう', pt: 'Caixão de areia.' },
  raikiri: { label: 'RAIKIRI', sub: 'A lâmina que corta o raio', voice: 'らいきり！', pt: 'Raikiri!' },
  shinra: { label: 'SHINRA TENSEI', sub: 'Tudo é empurrado para longe', voice: 'しんら てんせい！', pt: 'Shinra Tensei!' },
  kaiten: { label: 'KAITEN', sub: 'Defesa absoluta em rotação', voice: 'はっけ かいてん！', pt: 'Kaiten!' },
  agua: { label: 'PAREDÃO DE ÁGUA', sub: 'A maré engole a bola', voice: 'すいじんへき！', pt: 'Paredão de água!' },
};
