# Missões Florescer

Aplicativo Android para as psicólogas infantojuvenil acompanhar as **tarefas de casa da terapia**:

- **Criança**: cumpre missões, ganha estrelas, sobe de nível e monta um quebra-cabeça com a Pipoca.
- **Pais**: acompanham a semana, confirmam as missões, recebem dicas e trocam recados.
- **Psicóloga**: cadastra pacientes, convida as famílias por código, cria missões e vê a evolução.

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
| `assets/` | Ícone e tela de abertura (Pipoca) |
| `scripts/build-web.js` | Monta a pasta `www/` usada pelo app |
| `.github/workflows/android.yml` | Gera o APK/AAB no GitHub |

Para rodar no computador (opcional): `npm install && npm run sync`, depois abrir a pasta `android/` no Android Studio.
