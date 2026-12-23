/* =========================================================
   NEXO DESIGN — JavaScript do site
   ========================================================= */

/* ---------- CONFIGURAÇÃO DO WHATSAPP ----------
   Troque pelo SEU número: código do país (55) + DDD + número,
   só números, sem espaços ou traços. Exemplo: 5511987654321 */
const WHATSAPP_NUMERO = "5527997944659";
const WHATSAPP_MENSAGEM_PADRAO = "Olá! Vim pelo site da NEXO DESIGN e quero um orçamento.";

/* Coloca o link do WhatsApp em todos os botões com a classe "js-whatsapp".
   Se o botão tiver data-msg, usa aquela mensagem. */
document.querySelectorAll(".js-whatsapp").forEach((botao) => {
  const mensagem = botao.dataset.msg || WHATSAPP_MENSAGEM_PADRAO;
  botao.href = `https://wa.me/${WHATSAPP_NUMERO}?text=${encodeURIComponent(mensagem)}`;
  botao.target = "_blank";
  botao.rel = "noopener";
});

/* ---------- MENU DO CELULAR ---------- */
const menuBotao = document.querySelector(".menu-toggle");
const menu = document.querySelector(".nav");

menuBotao.addEventListener("click", () => {
  const aberto = menu.classList.toggle("is-open");
  menuBotao.setAttribute("aria-expanded", aberto);
});

// Fecha o menu ao clicar em um link
menu.querySelectorAll("a").forEach((link) => {
  link.addEventListener("click", () => {
    menu.classList.remove("is-open");
    menuBotao.setAttribute("aria-expanded", "false");
  });
});

/* ---------- ANO AUTOMÁTICO NO RODAPÉ ---------- */
document.getElementById("ano").textContent = new Date().getFullYear();

/* ---------- FILTROS DO PORTFÓLIO ----------
   Cada botão tem um data-filter e cada projeto um data-category.
   Ao clicar, mostra só os projetos daquela categoria. */
const filtros = document.querySelectorAll(".filter");
const projetos = document.querySelectorAll(".project");

filtros.forEach((filtro) => {
  filtro.addEventListener("click", () => {
    filtros.forEach((f) => f.classList.remove("is-active"));
    filtro.classList.add("is-active");

    const categoria = filtro.dataset.filter;
    projetos.forEach((projeto) => {
      const mostrar = categoria === "todos" || projeto.dataset.category === categoria;
      projeto.classList.toggle("is-hidden", !mostrar);
      if (mostrar) projeto.classList.add("is-visible");
    });
  });
});

/* ---------- ANIMAÇÕES AO ROLAR A PÁGINA ----------
   Os elementos com a classe "reveal" aparecem suavemente
   quando entram na tela. */
document.documentElement.classList.add("js");

if ("IntersectionObserver" in window) {
  const observador = new IntersectionObserver((entradas) => {
    entradas.forEach((entrada) => {
      if (entrada.isIntersecting) {
        entrada.target.classList.add("is-visible");
        observador.unobserve(entrada.target);
      }
    });
  }, { threshold: 0.12 });

  document.querySelectorAll(".reveal").forEach((el) => observador.observe(el));
} else {
  document.querySelectorAll(".reveal").forEach((el) => el.classList.add("is-visible"));
}

/* ---------- AMPLIAR IMAGENS DO PORTFÓLIO ---------- */
const lightbox = document.querySelector(".lightbox");
if (lightbox && lightbox.showModal) {
  const imgGrande = lightbox.querySelector("img");
  document.querySelectorAll(".project__zoom").forEach((botao) => {
    botao.addEventListener("click", () => {
      const img = botao.querySelector("img");
      imgGrande.src = img.src;
      imgGrande.alt = img.alt;
      lightbox.showModal();
    });
  });
  lightbox.querySelector(".lightbox__close").addEventListener("click", () => lightbox.close());
  // Fecha ao clicar fora da imagem
  lightbox.addEventListener("click", (e) => { if (e.target === lightbox) lightbox.close(); });
}
