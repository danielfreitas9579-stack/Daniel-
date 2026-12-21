/* =========================================================
   NEXO DESIGN — JavaScript do site
   ========================================================= */

/* ---------- CONFIGURAÇÃO DO WHATSAPP ----------
   Troque pelo SEU número: código do país (55) + DDD + número,
   só números, sem espaços ou traços. Exemplo: 5511987654321 */
const WHATSAPP_NUMERO = "5500000000000";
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
