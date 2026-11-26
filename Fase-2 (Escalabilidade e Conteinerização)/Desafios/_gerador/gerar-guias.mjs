// =============================================================
// gerar-guias.mjs - gera os guias dos Desafios da Fase 2 em PDF e em HTML
//
// Uso (PowerShell, na pasta Desafios; requer Node 18+ e Chrome ou Edge):
//   node _gerador/gerar-guias.mjs        (gera todos os guias)
//   node _gerador/gerar-guias.mjs 1      (só o Desafio 1)
//   node _gerador/gerar-guias.mjs 2      (só o Desafio 2)
//
// Para cada desafio, lê docs/fonte/guia.html e gera, na pasta docs/:
//   <nome>.pdf   - impressão A4, com cabeçalho/rodapé e numeração
//   <nome>.html  - versão interativa com botão "📋 Copiar" em cada comando
//
// Mesmo modelo dos guias do Tech Challenge da Fase 2:
//   - <pre class="ps"> = comando PowerShell; <pre class="gql"> = consulta GraphQL.
//     No HTML, o botão "📋 Copiar" copia o bloco; no PDF, o ícone "📋 copiar" abre o
//     HTML no mesmo comando (#cmd-N). O PDF guarda o caminho absoluto do HTML desta
//     máquina: gere de novo se a pasta mudar de lugar.
//   - <!--@file caminho--> é trocado pelo conteúdo real do arquivo em infra/
//     (guia e kit sempre iguais).
// =============================================================
import { readFileSync, writeFileSync, existsSync, mkdtempSync, rmSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { join, dirname, resolve } from "node:path";
import { tmpdir } from "node:os";
import { fileURLToPath, pathToFileURL } from "node:url";

const DESAFIOS = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const GUIAS = {
  1: { pasta: "Desafio-1-Docker-Meteora-Backend", nome: "Desafio_Docker_Meteora_Backend",
       titulo: "Desafio 1 - Docker: Meteora Backend (NestJS + Prisma + PostgreSQL)" },
  2: { pasta: "Desafio-2-Kubernetes-Basico", nome: "Desafio_Kubernetes_Basico",
       titulo: "Desafio 2 - Kubernetes Básico (KIND + Minikube)" },
};
const ROTULOS = { ps: "PowerShell (Windows)", gql: "GraphQL (Apollo Sandbox)" };

const esc = (s) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
const realce = (linha) => (/^\s*#/.test(linha) ? `<span class="c">${linha}</span>` : linha);

const cssCmd = `
  .cmd { position: relative; margin: 6px 0 8px; break-inside: avoid; }
  .cmd pre { margin: 0; padding-top: 20px; }
  .cmd .shell { position: absolute; top: 4px; left: 10px; font: 7pt "Segoe UI", Arial, sans-serif; color: #94a3b8; letter-spacing: .04em; text-transform: uppercase; }
  .cmd .copiar { position: absolute; top: 3px; right: 6px; font: 600 7.5pt "Segoe UI", Arial, "Segoe UI Emoji", sans-serif; color: #0f172a; background: #facc15;
    border: 0; border-radius: 4px; padding: 1px 7px; text-decoration: none; cursor: pointer; }
`;
const cssTela = `
  body { font-size: 15px; background: #fff; }
  main { max-width: 980px; margin: 0 auto; padding: 24px 20px 60px; }
  pre { font-size: 13px; } code { font-size: 13px; } table { font-size: 13.5px; }
  .cmd .copiar { font-size: 12px; padding: 3px 10px; } .cmd .shell { font-size: 10.5px; } .cmd pre { padding-top: 26px; }
  .cmd .copiar:hover { background: #fde047; }
  .cmd:target pre, .cmd.realce pre { outline: 3px solid #f59e0b; outline-offset: 2px; }
  .cmd { scroll-margin-top: 80px; }
  .aviso-topo { position: sticky; top: 0; background: #0f172a; color: #e2e8f0; font: 13px "Segoe UI", Arial, sans-serif; padding: 8px 16px; z-index: 5; }
`;
const jsCopiar = `
document.querySelectorAll('button.copiar').forEach(function (b) {
  b.addEventListener('click', function () {
    var texto = document.querySelector('#' + b.dataset.alvo + ' code').innerText;
    function ok() { b.textContent = '✔ Copiado'; setTimeout(function () { b.textContent = '📋 Copiar'; }, 1500); }
    function alternativo() {
      var t = document.createElement('textarea'); t.value = texto; document.body.appendChild(t);
      t.select(); document.execCommand('copy'); t.remove(); ok();
    }
    if (navigator.clipboard && window.isSecureContext) { navigator.clipboard.writeText(texto).then(ok, alternativo); } else { alternativo(); }
  });
});
if (location.hash) { var alvo = document.querySelector(location.hash); if (alvo) alvo.classList.add('realce'); }
`;

function navegador() {
  const candidatos = [
    process.env.CHROME_PATH,
    "C:/Program Files/Google/Chrome/Application/chrome.exe",
    "C:/Program Files (x86)/Google/Chrome/Application/chrome.exe",
    "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe",
    "C:/Program Files/Microsoft/Edge/Application/msedge.exe",
  ].filter(Boolean);
  const achado = candidatos.find(existsSync);
  if (!achado) throw new Error("Chrome ou Edge não encontrado (defina CHROME_PATH).");
  return achado;
}

function gerar({ pasta, nome, titulo }) {
  const raiz = join(DESAFIOS, pasta);
  const docs = join(raiz, "docs");
  const infra = join(raiz, "infra");
  const saidaPdf = join(docs, `${nome}.pdf`);
  const saidaHtml = join(docs, `${nome}.html`);

  let base = readFileSync(join(docs, "fonte", "guia.html"), "utf8")
    .replace(/\{\{TITULO\}\}/g, titulo);
  base = base.replace(/<!--@file (.+?)-->/g, (_, arq) => {
    const texto = readFileSync(join(infra, arq.trim()), "utf8").replace(/\r\n/g, "\n").trimEnd();
    const corpo = esc(texto).split("\n").map(realce).join("\n");
    return `<div class="file"><div class="fname">infra/${arq.trim()}</div><pre class="yaml">${corpo}</pre></div>`;
  });

  const comandos = (html, modo) => {
    let n = 0;
    return html.replace(/<pre class="(ps|gql)">([\s\S]*?)<\/pre>/g, (_, tipo, corpo) => {
      n++;
      const id = `cmd-${n}`;
      const botao = modo === "html"
        ? `<button class="copiar" type="button" data-alvo="${id}" title="Copiar o comando">📋 Copiar</button>`
        : `<a class="copiar" href="${nome}.html#${id}">📋 copiar</a>`;
      return `<div class="cmd" id="${id}"><span class="shell">${ROTULOS[tipo]}</span>${botao}<pre class="${tipo}"><code>${corpo}</code></pre></div>`;
    });
  };

  // ---- HTML interativo ----
  const html = comandos(base, "html")
    .replace("</style>", `${cssCmd}${cssTela}</style>`)
    .replace("<body>", `<body>\n<div class="aviso-topo">${esc(titulo)} · versão HTML do guia: use 📋 Copiar em cada comando e cole no terminal indicado no canto do bloco.</div>\n<main>`)
    .replace("</body>", `</main>\n<script>${jsCopiar}</script>\n</body>`);
  writeFileSync(saidaHtml, html, "utf8");

  // ---- PDF (ícone "📋 copiar" aponta para o HTML no mesmo comando) ----
  const pdfHtml = comandos(base, "pdf")
    .replace("</style>", `${cssCmd}</style>`)
    .replace("<head>", `<head>\n<base href="${pathToFileURL(docs + "/").href}">`);
  const tmp = mkdtempSync(join(tmpdir(), "guia-desafio-"));
  const htmlImpressao = join(tmp, "guia.print.html");
  writeFileSync(htmlImpressao, pdfHtml, "utf8");
  execFileSync(navegador(), [
    "--headless=new", "--disable-gpu", "--no-pdf-header-footer", "--allow-file-access-from-files",
    `--user-data-dir=${join(tmp, "perfil")}`, `--print-to-pdf=${saidaPdf}`, pathToFileURL(htmlImpressao).href,
  ], { stdio: "ignore" });
  rmSync(tmp, { recursive: true, force: true });

  const nCmd = (html.match(/class="cmd"/g) || []).length;
  console.log(`OK  ${pasta}/docs/${nome}.pdf + .html | ${nCmd} comandos com 📋 Copiar`);
}

const escolha = process.argv[2];
const lista = escolha ? [escolha] : Object.keys(GUIAS);
for (const k of lista) {
  if (!GUIAS[k]) { console.error(`Desafio desconhecido: ${k} (use: ${Object.keys(GUIAS).join(", ")})`); process.exit(1); }
  gerar(GUIAS[k]);
}
