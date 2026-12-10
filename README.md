# Missões Florescer

Aplicativo Android, com cara de jogo, para psicólogas acompanharem as **tarefas de casa da terapia** de adolescentes:

- **Jovem**: escolhe um personagem 3D, cumpre missões, ganha estrelas, sobe de nível, desbloqueia cenários e escreve um diário que só a psicóloga lê. O personagem reage ao humor do dia.
- **Pais** (se a psicóloga ligar): acompanham a semana, confirmam as missões, recebem dicas e trocam recados.
- **Psicóloga**: cadastra pacientes, convida por código, cria missões, lê o diário, decide se a família participa e vê a evolução.

Os dados ficam no **Supabase** (login, banco e fotos), com regras de acesso por família.

## Baixar o app

👉 **[Baixar o APK mais recente](https://github.com/marianadalapicola-web/miss-es-florescer-/releases/latest/download/missoes-florescer.apk)**

Todo envio para a branch `main` gera um APK novo automaticamente (aba **Actions**) e publica em **Releases**.

## Primeira configuração

Siga o [GUIA.md](GUIA.md): criar o Supabase, colar o `supabase/schema.sql`, preencher `web/config.js` e liberar a conta da psicóloga.

## Estrutura

| Pasta | O que é |
|---|---|
| `web/index.html` | O app inteiro (React + Tailwind), em um arquivo |
| `web/config.js` | **Única configuração**: Supabase (nome/CRP de cada psicóloga ficam no perfil dela) |
| `supabase/schema.sql` | Tabelas, regras de segurança e fotos |
| `android/` | Projeto Android (Capacitor) |
| `web/personagens/` | Personagens 3D (`.glb`) e as imagens de cada um |
| `assets/` | Ícone e tela de abertura (gerados a partir dos personagens) |
| `scripts/build-web.js` | Monta a pasta `www/` usada pelo app |
| `.github/workflows/android.yml` | Gera o APK/AAB no GitHub |

Para rodar no computador (opcional): `npm install && npm run sync`, depois abrir a pasta `android/` no Android Studio.
