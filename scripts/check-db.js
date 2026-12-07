// Confere se o banco do Supabase foi criado (roda no GitHub, mostra avisos na aba Actions)
global.window = {}; require("../web/config.js");
const { supabaseUrl: U, supabaseAnonKey: K } = window.MISSOES_CONFIG;
(async () => {
  if (!U || !K) { console.log("::notice::Supabase não configurado: o app vai abrir em modo demonstração."); return; }
  const h = { apikey: K, Authorization: `Bearer ${K}`, "Content-Type": "application/json" };
  let ok = 0;
  for (const t of ["profiles", "patients", "family_links", "missions", "logs", "moods", "messages"]) {
    const r = await fetch(`${U}/rest/v1/${t}?select=*&limit=1`, { headers: h }).catch(e => ({ status: 0, text: async () => String(e) }));
    const body = (await r.text()).slice(0, 160);
    if (r.status === 200) { ok++; console.log(`::notice::Tabela ${t}: OK`); } else console.log(`::warning::Tabela ${t}: problema (${r.status}) ${body}`);
  }
  for (const [fn, args] of [["join_patient", { code: "X" }], ["stars_before", { since: "2020-01-01" }]]) {
    const r = await fetch(`${U}/rest/v1/rpc/${fn}`, { method: "POST", headers: h, body: JSON.stringify(args) });
    const body = (await r.text()).slice(0, 160);
    const exists = !/PGRST202|Could not find the function/.test(body);
    console.log(exists ? `::notice::Função ${fn}: existe (${r.status})` : `::warning::Função ${fn}: NÃO encontrada — rode a parte 9 do SQL`);
  }
  console.log(`::notice::Banco: ${ok} de 7 tabelas encontradas.`);
})();
