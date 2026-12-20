# Lendas do Chakra — O Despertar

RPG de ação 3D com visual de anime, para Android, em Godot 4.5 com GDScript. Funciona offline, em modo de um jogador e com a tela na horizontal.
Esta versão traz três capítulos completos:

- **Capítulo 1 — O Despertar:** Vila de Aokiri, Bosque das Sombras e Templo Abandonado, com o chefe **Varkun**.
- **Capítulo 2 — A Voz da Cinza:** Terras de Brasa, com a aliada **Isuzu**, a técnica **Lança Celeste** e a chefe **Ignara**.
- **Capítulo 3 — O Segredo de Hoshin:** a verdade sobre a mãe de Kaito, os Picos de Shirayuki, o retorno de **Varkun** como aliado, a evolução **Forma Desperta** e a primeira batalha contra **Sairen**.

Ao todo são 10 missões principais e 5 secundárias.

> Os personagens, nomes, cenários, músicas e a história são originais. Nada vem de animes existentes.

---

## 1. Estrutura do projeto

```
LendasDoChakra/
  project.godot           configuração do projeto (autoloads, renderizador Compatibility)
  export_presets.cfg      predefinições de exportação: Web e Android
  scenes/                 main.tscn (cena inicial) e cenas de teste
  scripts/
    autoload/             Events, Db (dados), Settings, SaveSystem, Game (estado), Audio
    player/               jogador, câmera em 3ª pessoa, controles (toque e teclado)
    combat/               projéteis e modelo animado
    enemies/              IA dos inimigos e chefes (boss_varkun.gd, boss_ignara.gd)
    maps/                 Vila de Aokiri, Bosque das Sombras, Templo Abandonado, Terras de Brasa e objetos
    npc/                  NPCs com rotina, diálogos e loja; aliada que acompanha o jogador (ally.gd)
    interfaces/           HUD, minimapa, botões de toque, diálogos, menus e telas
    fx/                   efeitos (explosões, ondas, pilares de luz, raios) e materiais
    tests/                testes automáticos (não entram no APK)
  data/                   JSON de técnicas, itens, inimigos, missões e diálogos
  assets/                 personagens .glb, shaders, fontes, áudio e ícones
  tools/                  scripts que geram os personagens (Blender) e o áudio
```

Os números do jogo (dano, preços, XP, missões) ficam nos arquivos de `data/`. Para ajustar o equilíbrio, mude ali, sem mexer no código.

---

## 2. Como testar

### Testes automáticos (no computador)

```bash
# joga os Capítulos 1, 2 e 3 inteiros sem tela e confere 130 pontos
# (XP, atributos, loja, missões, chefe e save corrompido ou adulterado)
godot --headless res://scenes/tests/smoke.tscn          # deve terminar com "SMOKE OK"

# tira fotos de cada técnica (precisa de tela, ou de xvfb-run no Linux)
godot res://scenes/tests/fx_shots.tscn                  # as fotos vão para a pasta user://
godot res://scenes/tests/brasa_shots.tscn               # fotos das Terras de Brasa e da chefe Ignara
```

### No celular

- **Pelo link de teste no navegador:** no Chrome do Android, com o celular deitado.
- **Pelo APK:** veja a seção 3.

**Checklist do teste no aparelho:** não dá para fazer estes testes sem um celular de verdade.

- [ ] O jogo abre e o menu aparece.
- [ ] O joystick move o personagem.
- [ ] Arrastar o dedo do lado direito gira a câmera.
- [ ] Todos os botões respondem: atacar, esquivar, pular, defender e as técnicas.
- [ ] O jogo roda a pelo menos 30 FPS. Se ficar lento, use **Configurações → Gráficos → Baixa**.
- [ ] O som e os controles de volume funcionam.
- [ ] O progresso volta depois de fechar o app à força.
- [ ] Os botões não ficam escondidos atrás do recorte da câmera.

---

## 3. Gerar o APK de teste

Você precisa de:

- **Godot 4.5.1**
- os **Export Templates 4.5.1**, instalados pelo menu *Editor → Gerenciar Modelos de Exportação*
- **JDK 17**
- **Android SDK**, com *platform-tools*, *build-tools* e *platform android-36*

**Passos:**

1. No Godot, abra *Editor → Configurações do Editor → Exportar → Android* e preencha os caminhos do **Java SDK** e do **Android SDK**.
2. Abra *Projeto → Exportar…* e escolha **Android**.
3. Clique em **Exportar Projeto** e marque *Exportar com Depuração* para gerar o `.apk` de teste.
   - O Godot assina o APK de teste com a chave de depuração, que ele cria sozinho.
4. Passe o APK para o celular e instale. É preciso permitir *instalar apps desconhecidos*.

**Sem computador:** o app oficial **Godot Editor** existe para Android. Ele abre e roda o projeto no celular, mas a exportação de APK por ele tem limitações e não substitui o passo no computador para a Play Store.

---

## 4. Gerar o AAB para a Google Play

A Play Store só aceita **Android App Bundle (.aab)**, e o Godot só gera esse formato com o **build Gradle**.

1. *Projeto → Instalar Modelo de Build Android…* (cria a pasta `android/`).
2. Na predefinição **Android**, configure:
   - `Gradle Build → Use Gradle Build` = ligado
   - `Gradle Build → Export Format` = **Export AAB**
   - `Gradle Build → Target SDK` = **36**
     - Desde 31/08/2026, a Play exige **Android 16 (API 36)** para apps novos.
     - O padrão do Godot 4.5 é 35, por isso este campo precisa ser preenchido.
     - Confira a regra atual em <https://developer.android.com/google/play/requirements/target-sdk>.
   - `Version → Code`: um número inteiro que **aumenta a cada envio** (1, 2, 3…).
   - `Version → Name`: o nome da versão, por exemplo `1.0.0`.
   - `Package → Unique Name`: `com.lendasdochakra.despertar`.
     - Ele não pode mudar depois do primeiro envio.
     - Troque agora se quiser outro nome.
3. Crie a **chave de envio (upload key)**, **fora da pasta do projeto**:

   ```bash
   keytool -genkeypair -v -keystore ~/chaves/lendas-upload.jks -alias lendas \
           -keyalg RSA -keysize 2048 -validity 10000
   ```

   - Guarde o arquivo e a senha em dois lugares seguros.
   - **Nunca coloque a chave nem a senha no Git.** O `.gitignore` já ignora `*.jks` e `*.keystore`.
   - Na Play, ative o **Play App Signing**. Assim o Google guarda a chave final, e se você perder a chave de envio dá para trocar por uma nova.
4. Em *Keystore → Release*, aponte para o arquivo `.jks` e informe o usuário e a senha.
   - Esses dados ficam em `export_credentials.cfg`, dentro da pasta `.godot/`, que já é ignorada pelo Git.
5. Clique em **Exportar Projeto** **sem** marcar depuração. O resultado é o `.aab`.

---

## 5. Publicar na Google Play (passo a passo para o dono da conta)

Nada é publicado automaticamente. Quem envia, revisa e aprova é sempre o dono da conta.

1. **Crie a conta de desenvolvedor** em <https://play.google.com/console>.
   - A taxa única é de US$ 25.
   - É preciso verificar a identidade.
   - Se for menor de idade, a conta fica no nome de um adulto responsável.
2. **Faça o teste fechado.** Contas pessoais novas precisam de **12 testadores durante 14 dias** antes de liberar a produção. Confira a regra atual no Play Console.
3. **Monte a ficha da loja:**
   - Nome: *Lendas do Chakra — O Despertar* (até 30 caracteres).
   - Descrição curta, de até 80 caracteres. Sugestão: *"RPG de ação ninja em 3D: desperte seu poder e enfrente a Ordem da Cinza."*
   - Descrição completa, que deve contar **só o que existe de verdade no jogo**.
   - Ícone de 512×512 (`assets/icons/icon.png`).
   - Imagem de destaque de 1024×500.
   - Pelo menos 2 capturas de tela, que devem ser tiradas no celular.
4. **Faça a classificação indicativa:** responda ao questionário IARC. O jogo tem violência de fantasia sem sangue.
5. **Preencha a segurança dos dados:**
   - Esta versão **não coleta nem envia dados**: funciona offline e não tem anúncios, contas, nem permissão de internet.
   - Responda o formulário de acordo com isso.
   - Se anúncios ou compras forem adicionados depois, esse formulário **muda** e precisa ser atualizado.
6. **Publique a política de privacidade** numa URL pública, por exemplo no GitHub Pages. Ela é obrigatória mesmo para jogos que não coletam dados.
7. **Envie o `.aab`** na faixa de teste fechado, depois na produção, e aguarde a revisão do Google.

---

## 6. Monetização (planejada, ainda não implementada)

Esta versão **não tem anúncios nem compras**, e nenhum botão finge comprar algo. O plano é este:

| Recurso | Como seria | Regras |
|---|---|---|
| Anúncio recompensado opcional | Só quando o jogador toca em "assistir para ganhar", por exemplo +50% de moedas ao sair de uma área | Nunca durante combate, diálogo ou cena |
| Remover anúncios | Compra única (produto não consumível) | Tira apenas os anúncios opcionais |
| Roupas e skins | Compra única de cosméticos | Só mudam a aparência, sem ganho de força |
| Pacotes de personalização | Cores de aura e efeitos de técnica | Só cosméticos |

O jogo continua justo para quem não paga: tudo o que dá força se ganha jogando, e não há caixas pagas aleatórias.

**O que é preciso antes de implementar:**

- Conta no Play Console, com os produtos criados lá. Os IDs vêm de lá e não devem ser inventados.
- Para compras: o plugin oficial **GodotGooglePlayBilling** (Play Billing Library) e um **servidor** que confira cada compra pela *Google Play Developer API* antes de liberar o item.
- Para anúncios: conta no AdMob e um plugin AdMob para Godot. A permissão de internet passa a ser necessária e o formulário de segurança de dados muda.

---

## 7. Desempenho

- **Renderizador Compatibility (OpenGL ES 3):** é o mais leve e funciona na maioria dos Android.
- **Configurações → Gráficos (Baixa / Média / Alta):** controla sombras, luzes de lanternas, partículas e escala de renderização.
- **Um mapa por vez:** a vila, o bosque e o templo são carregados separadamente.
- **Árvores e grama em MultiMesh:** poucos objetos na cena, o que deixa o jogo mais leve.
- **Tamanho:** os modelos 3D são low-poly e os arquivos do jogo têm poucos MB. O APK fica bem abaixo do limite de 3 GB, mas o tamanho real deve ser conferido depois de exportar.

---

## 8. Salvamento

O jogo salva sozinho ao concluir missões, ao trocar de mapa, a cada 60 segundos e ao fechar o app.

Para não perder progresso, o salvamento funciona assim:

1. **Gravação segura:** grava primeiro num arquivo temporário e só depois troca pelo save de verdade.
2. **Cópia de segurança:** mantém o `save.bak` com o save anterior.
3. **Verificação:** confere uma soma de verificação (checksum) e a versão do formato.
4. **Recuperação:** se o save estiver corrompido ou adulterado, o jogo volta para a cópia de segurança.
