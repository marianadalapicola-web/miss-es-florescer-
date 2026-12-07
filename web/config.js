// =====================================================================
// CONFIGURAÇÃO DO APP — é só este arquivo que você precisa editar.
// Dá para editar direto no site do GitHub (ícone de lápis). Ao salvar,
// o GitHub gera um APK novo sozinho (aba "Actions").
// =====================================================================
// Com supabaseUrl vazio, o app abre em MODO DEMONSTRAÇÃO (dados fictícios).
window.MISSOES_CONFIG = {
  supabaseUrl: "https://gkonlvrzbfgacrytryvq.supabase.co", // Supabase > Project Settings > API
  supabaseAnonKey: "sb_publishable_awMg7MdDFS9TCRiqWTp6bw_TeILgziG", // chave "publishable" — pode ficar pública (NUNCA a "service_role")
  clinic: {
    psychologistName: "Dra. Mariana Dalapicola",
    crp: "CRP 09/67895",
    privacyUrl: "",      // link da política de privacidade (opcional, recomendado)
    webUrl: "https://marianadalapicola-web.github.io/miss-es-florescer-/", // versão para iPhone (abrir no Safari)
    downloadUrl: "https://github.com/marianadalapicola-web/miss-es-florescer-/releases/latest/download/missoes-florescer.apk", // link do APK (vai junto no convite)
  },
};
