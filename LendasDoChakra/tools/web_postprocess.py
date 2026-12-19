"""
web_postprocess.py — prepara a versão de navegador (teste) para ser hospedada
em serviços com limite de tamanho por arquivo: divide o .wasm em partes e
injeta um carregador que junta as partes antes de o Godot iniciar.
Uso: python3 tools/web_postprocess.py build/web
"""
import os, re, sys, json

d = sys.argv[1]
html_p = os.path.join(d, 'index.html')
wasm = os.path.join(d, 'index.wasm')
pck = os.path.join(d, 'index.pck')
PART = 18 * 1024 * 1024

def split(path, prefix):
    data = open(path, 'rb').read()
    names = []
    for i in range(0, len(data), PART):
        n = f'{prefix}-{len(names)}.wasm'
        open(os.path.join(d, n), 'wb').write(data[i:i + PART])
        names.append(n)
    os.remove(path)
    return names

parts = {'index.wasm': split(wasm, 'engine'), 'index.pck': split(pck, 'data')}
loader = """<script>
// Junta os arquivos divididos (limite de tamanho por arquivo da hospedagem)
(function(){
  const PARTS = %s;
  const orig = window.fetch.bind(window);
  window.fetch = async function(input, init){
    const url = typeof input === 'string' ? input : input.url;
    const name = url.split('?')[0].split('/').pop();
    if (PARTS[name]) {
      const bufs = await Promise.all(PARTS[name].map(p => orig(new URL(p, location.href).href).then(r => { if(!r.ok) throw new Error('falha ao baixar '+p); return r.arrayBuffer(); })));
      const type = name.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream';
      return new Response(new Blob(bufs, {type}), {status: 200, headers: {'Content-Type': type}});
    }
    return orig(input, init);
  };
})();
</script>
""" % json.dumps(parts)
h = open(html_p, encoding='utf-8').read()
h = h.replace('<script src="index.js"></script>', loader + '<script src="index.js"></script>')
h = h.replace('"ensureCrossOriginIsolationHeaders":true', '"ensureCrossOriginIsolationHeaders":false')
open(html_p, 'w', encoding='utf-8').write(h)
for f in os.listdir(d):
    if f.endswith('.png') and f != 'index.png':
        pass
print(json.dumps(parts))
