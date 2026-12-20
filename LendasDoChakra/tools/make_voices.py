"""Gera as falas do jogo (diálogos + gritos de combate) com voz sintética offline.

Voz: Piper TTS, modelo pt-br "edresson" (CC BY 4.0, https://github.com/Edresson/TTS-Portuguese-Corpus).
Cada personagem recebe um perfil (tom, velocidade, eco) aplicado com ffmpeg/rubberband,
para que todos não soem iguais.

Uso:
    pip install piper-tts
    python3 tools/make_voices.py /caminho/pt-br-edresson-low.onnx
Saída: assets/audio/voice/<dialogo>_<n>.ogg  e  assets/audio/voice/bark_<id>.ogg
Gera também data/voices.json (lista do que existe, para o jogo não procurar arquivos que faltam).
"""
import json, os, re, subprocess, sys, tempfile, wave

from piper import PiperVoice, SynthesisConfig

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio", "voice")

# tom (semitons), velocidade da fala (length_scale: maior = mais devagar), eco
PROFILES = {
    "kaito":    (3.0, 0.95, None),
    "hoshin":   (-2.5, 1.12, None),
    "narrador": (-0.5, 1.08, "aecho=0.8:0.5:60:0.25"),
    "isuzu":    (6.0, 0.95, None),
    "varkun":   (-5.0, 1.12, "aecho=0.8:0.6:40:0.2"),
    "varkun_m": (-4.0, 1.12, None),
    "goro":     (-3.0, 1.05, None),
    "sen":      (-1.5, 1.18, "aecho=0.8:0.5:80:0.2"),
    "ignara":   (5.0, 1.05, "aecho=0.8:0.6:50:0.3"),
    "sairen":   (4.0, 1.08, "aecho=0.8:0.6:70:0.3"),
    "sairen_r": (4.0, 1.08, "aecho=0.8:0.6:70:0.3"),
    "ryo":      (2.0, 0.9, None),
    "mirei":    (6.5, 0.95, None),
    "tomo":     (-1.0, 1.2, None),
    "aya":      (7.0, 0.95, None),
    "aoi":      (5.5, 1.1, "aecho=0.8:0.7:120:0.35"),
    "renegado": (-1.0, 0.95, None),
}

# gritos curtos de combate: id -> (personagem, texto)
BARKS = {
    "kaito_lamina_vento": ("kaito", "Lâmina de Vento!"),
    "kaito_esfera_chakra": ("kaito", "Esfera de Chakra!"),
    "kaito_passo_relampago": ("kaito", "Passo Relâmpago!"),
    "kaito_pulso_celeste": ("kaito", "Pulso Celeste!"),
    "kaito_lanca_celeste": ("kaito", "Lança Celeste!"),
    "kaito_ceu_partido": ("kaito", "Lâmina do Céu Partido!"),
    "kaito_atk1": ("kaito", "Rá!"),
    "kaito_atk2": ("kaito", "Toma!"),
    "kaito_atk3": ("kaito", "Iá!"),
    "kaito_hurt": ("kaito", "Ai!"),
    "kaito_levelup": ("kaito", "Estou ficando mais forte!"),
    "kaito_vitoria": ("kaito", "Consegui!"),
    "kaito_cura": ("kaito", "Bem melhor."),
    "isuzu_tiro1": ("isuzu", "Te cubro, Kaito!"),
    "isuzu_tiro2": ("isuzu", "Na mira!"),
    "isuzu_tiro3": ("isuzu", "Fica atrás de mim!"),
    "varkun_especial": ("varkun", "Sentença das Cinzas!"),
    "varkun_inicio": ("varkun", "Você vai virar cinza, garoto!"),
    "varkun_fase2": ("varkun", "Agora eu vou a sério!"),
    "ignara_especial": ("ignara", "Véu das Mil Brasas!"),
    "ignara_inicio": ("ignara", "Queime comigo!"),
    "sairen_especial": ("sairen_r", "Eclipse de Cinzas!"),
    "sairen_inicio": ("sairen_r", "Mostre o que ela deixou em você."),
    "sairen_sombras": ("sairen_r", "Sombras, venham!"),
    "sairen_fuga": ("sairen_r", "Isso ainda não acabou."),
}


def clean(text: str) -> str:
    t = text.replace("\"", "").replace("“", "").replace("”", "")
    t = re.sub(r"\.\.\.+", ", ", t)
    t = t.replace("—", ", ").replace("·", ", ")
    t = re.sub(r"\s+", " ", t).strip(" ,")
    return t


def render(voice: PiperVoice, speaker: str, text: str, dst: str) -> None:
    pitch, speed, fx = PROFILES.get(speaker, (0.0, 1.0, None))
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        raw = tmp.name
    with wave.open(raw, "wb") as wf:
        voice.synthesize_wav(clean(text), wf, SynthesisConfig(length_scale=speed, noise_scale=0.6, noise_w_scale=0.7))
    chain = ["aresample=44100"]
    if abs(pitch) > 0.01:
        chain.append("rubberband=pitch=%.4f" % (2 ** (pitch / 12.0)))
    chain += ["highpass=f=90", "equalizer=f=3000:t=q:w=1.2:g=3", "acompressor=threshold=-18dB:ratio=3:attack=5:release=80"]
    if fx:
        chain.append(fx)
    chain += ["loudnorm=I=-16:TP=-1.5", "aresample=22050"]
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw, "-af", ",".join(chain),
                    "-ac", "1", "-c:a", "libvorbis", "-q:a", "3", dst], check=True)
    os.remove(raw)


def main() -> None:
    model = sys.argv[1] if len(sys.argv) > 1 else "/opt/tts/voice/pt-br-edresson-low.onnx"
    voice = PiperVoice.load(model)
    os.makedirs(OUT, exist_ok=True)
    dlg = json.load(open(os.path.join(ROOT, "data", "dialogues.json"), encoding="utf-8"))
    made = {"lines": {}, "barks": []}
    for did, lines in dlg["lines"].items():
        ok = []
        for i, (spk, text) in enumerate(lines):
            if not clean(text):
                continue
            render(voice, spk, text, os.path.join(OUT, "%s_%d.ogg" % (did, i)))
            ok.append(i)
        made["lines"][did] = ok
    for bid, (spk, text) in BARKS.items():
        render(voice, spk, text, os.path.join(OUT, "bark_%s.ogg" % bid))
        made["barks"].append(bid)
    json.dump(made, open(os.path.join(ROOT, "data", "voices.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("vozes:", sum(len(v) for v in made["lines"].values()), "falas +", len(made["barks"]), "gritos")


if __name__ == "__main__":
    main()
