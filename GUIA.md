# Guia de configuração — Missões Florescer (app Android)

Tempo: uns 20 minutos, uma única vez. Você não precisa instalar nada no computador:
tudo é feito no navegador (Supabase e GitHub) e o GitHub gera o app sozinho.

> Enquanto o `web/config.js` estiver vazio, o app abre em **modo demonstração** (dados fictícios).
> Dá para instalar e testar o visual antes de configurar o banco.

---

## 1. Criar o banco no Supabase (grátis)

1. Entre em <https://supabase.com> e crie uma conta.
2. **New project** → Name: `missoes-florescer` → crie e guarde uma senha forte →
   **Region: South America (São Paulo)**.
3. Espere o projeto ficar pronto (~2 min).

## 2. Criar tabelas e regras de segurança

1. Menu **SQL Editor** → **New query**.
2. Abra [`supabase/schema.sql`](supabase/schema.sql) aqui no GitHub, botão **Copy raw file**, cole no Supabase.
3. **Run**. Deve aparecer *Success. No rows returned*.

## 3. E-mails de confirmação (código de 6 dígitos)

O app não usa links de site: a pessoa digita um **código** que chega no e-mail.

1. **Authentication → Emails (Email Templates)**:
   - **Confirm signup** — troque o texto por:
     ```
     <h2>Missões Florescer</h2><p>Seu código para confirmar a conta é: <b>{{ .Token }}</b></p>
     ```
   - **Reset password** (ou *Reset Password*) — troque por:
     ```
     <h2>Missões Florescer</h2><p>Seu código para criar uma nova senha é: <b>{{ .Token }}</b></p>
     ```
2. Mais simples (opcional): em **Authentication → Sign In / Providers → Email**, desligar
   **Confirm email**. Aí a conta já entra direto após o cadastro (o "esqueci minha senha"
   continua usando o código do passo acima).

## 4. Ligar o app ao banco

1. No Supabase: **Project Settings → API** (ou **API Keys**). Copie:
   - **Project URL** (ex.: `https://abcdefgh.supabase.co`)
   - chave **anon / publishable** (pode ficar pública; quem protege os dados são as regras do passo 2).
     ⚠️ Nunca use a chave **service_role / secret**.
2. Aqui no GitHub, abra [`web/config.js`](web/config.js) → ícone de **lápis** (Edit).
3. Cole a URL e a chave, troque o nome da psicóloga e o CRP → **Commit changes**.
4. Vá na aba **Actions**: o GitHub começa a gerar o APK novo (uns 5 a 10 minutos).
   Quando ficar verde ✅, o app novo está em **Releases**.

## 5. Instalar no celular (Android)

1. No celular, abra o link:
   <https://github.com/marianadalapicola-web/miss-es-florescer-/releases/latest/download/missoes-florescer.apk>
2. O Android vai pedir para **permitir instalar apps desta fonte** (navegador/Arquivos) → permitir.
3. Toque em **Instalar**. O ícone da Pipoca aparece na tela inicial.

Atualizações: basta baixar e instalar o APK novo por cima (os dados ficam no Supabase).

## 6. Psicólogas e administradora

- A administradora é a conta do e-mail definido no final do `supabase/schema.sql` (linha `update public.profiles set is_admin = true ...`). Troque o e-mail antes de rodar.
- Outra psicóloga baixa o app, toca em **Criar conta → Psicóloga**, informa nome e CRP e aguarda.
- Você abre a aba **Admin**, confere o pedido e toca em **Aprovar**. Ela passa a ter o painel dela, com os próprios pacientes (ninguém vê os pacientes das outras).
- Nome e CRP de cada psicóloga são editados no próprio painel (botão **editar**) e aparecem para as famílias dela.
- **Clínicas:** na aba Admin, crie a clínica e escolha a clínica de cada psicóloga.
- **Suspender:** bloqueia o acesso sem apagar nada e pode ser desfeito (**Reativar**).
- **Transferir:** passa todos os pacientes de uma psicóloga para outra ativa. Faça antes de desativar quem sair.
- Quem já tem conta de família pode usar **Pedir acesso ao painel** na tela do código.

## 7. Pacientes e famílias

1. **Cadastrar paciente** (nome, idade, responsável e avatar).
2. **Copiar convite** → cole no WhatsApp da família. A mensagem já leva o link do app e o código.
3. A família instala o app, cria a conta, aceita o termo e digita o código.
   Pais e criança usam a mesma conta (abas **Criança** e **Pais**).
4. Crie as missões em **Nova missão**. Tudo o que a família marca aparece para você em segundos.

---

## Segurança e LGPD

- Cada família só vê as crianças às quais se conectou; a psicóloga só vê os próprios pacientes.
- Família não cria missões e não consegue enviar recado como "psicóloga". As regras ficam no banco.
- Fotos em área privada, com links temporários.
- Use um termo de consentimento dos responsáveis e, se tiver, coloque o link da política de privacidade
  em `privacyUrl` (aparece no cadastro). Evite diagnósticos nos recados: o app não substitui o prontuário.

## Plano gratuito do Supabase

- Se o projeto ficar ~1 semana sem uso, o Supabase pausa (os dados não se perdem; você recebe e-mail).
  Para reativar: painel → projeto → **Resume project**.
- Não há backup automático no plano gratuito. Com uso real, considere o plano Pro.

## Publicar na Play Store (quando quiser)

O APK de hoje é assinado com uma **chave de teste** (serve para instalar direto e atualizar por cima).
Para a Play Store:

1. Conta no **Google Play Console** (taxa única de US$ 25).
2. Contas **pessoais** novas precisam fazer um **teste fechado com pelo menos 12 testadores por 14 dias
   seguidos** antes de liberar a publicação (contas de organização/empresa não têm essa regra).
3. Criar a **chave definitiva** e cadastrar em **Settings → Secrets and variables → Actions**:
   `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`.
   A partir daí o GitHub gera o `missoes-florescer.aab` assinado para enviar à Play Store.
   (Peça ajuda ao Claude para gerar essa chave com segurança.)
4. Ao trocar para a chave definitiva, quem tem o APK de teste precisa desinstalar e instalar de novo
   uma única vez (os dados continuam no Supabase).

## iPhone

O projeto usa Capacitor, então dá para gerar a versão iOS depois. Para isso é preciso uma conta
**Apple Developer** (US$ 99/ano) e um Mac (ou um serviço de build na nuvem).
