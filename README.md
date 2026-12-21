# NEXO DESIGN — Site da agência

Site de apresentação da NEXO DESIGN, agência de design para barbearias.
Feito só com **HTML, CSS e JavaScript**, sem nenhum serviço pago.

## Estrutura de pastas

```
Daniel-/
├── index.html        → o conteúdo do site (textos, seções, botões)
├── css/
│   └── style.css     → a aparência (cores, fontes, tamanhos, versão celular)
├── js/
│   └── main.js       → o comportamento (menu do celular e link do WhatsApp)
└── img/              → imagens (logo, favicon e artes demonstrativas)
    └── projetos/     → as 6 artes conceituais do portfólio
```

Pense em uma casa:
- **HTML** é a estrutura (paredes e cômodos).
- **CSS** é a decoração (cores e móveis).
- **JavaScript** é a parte elétrica (o que acontece quando você clica).

## Seções do site (em `index.html`)

| Seção | Identificador | O que tem |
|---|---|---|
| Página inicial | `#inicio` | Título, frase de apresentação e botões |
| A Marca | `#marca` | Apresentação da NEXO DESIGN |
| Portfólio | `#portfolio` | 6 projetos conceituais com filtros por categoria |
| Serviços | `#artes` | Serviços oferecidos |
| Como funciona | `#etapas` | As 5 etapas de trabalho e o botão de orçamento |
| Preços | `#servicos` | Pacotes e preços iniciais |
| Contato | `#contato` | Botão do WhatsApp |

### Como adicionar um projeto ao portfólio

1. Coloque a imagem na pasta `img/projetos/` (de preferência no formato 4:3, como 1200×900).
2. No `index.html`, copie um bloco `<article class="project" ...>` inteiro e troque a imagem, o título e a descrição.
3. Em `data-category`, use uma destas categorias: `barbearias`, `restaurantes`, `lojas`, `beleza`, `identidade-visual` ou `web-design`.
4. Se for um trabalho **real** de cliente (com autorização), apague o selo "Projeto conceitual" daquele cartão.

## O que você precisa trocar

1. **Seu número de WhatsApp:** em `js/main.js`, linha `const WHATSAPP_NUMERO = "5500000000000";`.
   Use 55 + DDD + número, só os números. Exemplo: `5511987654321`.
2. **Preços:** em `index.html`, procure por `R$` e ajuste os valores.
3. **Cores (opcional):** em `css/style.css`, no bloco `CORES DA MARCA` no topo (preto #090909, roxo #7028FF e roxo claro #A78BFA).
4. **Imagens:** quando tiver trabalhos reais, coloque as imagens na pasta `img/`
   com o mesmo nome (`portfolio-1.png`, por exemplo) e troque o nome no `index.html`.

## Como ver o site no seu computador

Baixe a pasta e dê dois cliques no arquivo `index.html`. Ele abre no navegador.

## Como publicar de graça (GitHub Pages)

1. Entre no repositório no GitHub.
2. Clique em **Settings** (Configurações) → **Pages**.
3. Em **Branch**, escolha a branch do site e a pasta `/ (root)`. Clique em **Save**.
4. Espere 1 ou 2 minutos. O endereço aparece no topo da página, algo como
   `https://seu-usuario.github.io/Daniel-/`.

> Para o GitHub Pages ser gratuito, o repositório precisa ser **público**.

### Alternativa: Netlify Drop (sem GitHub)

1. Acesse https://app.netlify.com/drop
2. Arraste a pasta do site para a página.
3. Pronto: ele gera um link. Crie uma conta grátis para o link não expirar.
