# KUNANGA — Plataforma web

Aplicação web React + TypeScript + Vite, com backend Supabase (PostgreSQL, Auth, Realtime e Storage). A interface não inclui perfis, publicações, empresas ou anúncios de demonstração: os módulos apresentam estados vazios até existirem dados reais.

## O que está incluído

- Autenticação por e-mail/palavra-passe, confirmação por e-mail e recuperação de acesso.
- OAuth Google e Apple através do Supabase Auth (depende de credenciais próprias dos fornecedores).
- Perfil editável e preferência de tema claro/escuro/sistema guardada no servidor.
- Comunidade com publicações, reacções e comentários.
- Categorias de oportunidades: emprego, estágio, bolsa e formação.
- Candidaturas, oportunidades guardadas e mensagens com subscrição Realtime.
- Esquema PostgreSQL, políticas Row Level Security, buckets privados e publicação de eventos.
- Layout responsivo e navegação mobile.

## Requisitos para lançar com utilizadores reais

1. Criar um projecto em https://supabase.com/dashboard.
2. Executar `supabase/migrations/0001_initial_schema.sql` no SQL Editor do projecto.
3. Copiar `.env.example` para `.env.local` e preencher `VITE_SUPABASE_URL` e `VITE_SUPABASE_ANON_KEY` (publishable/anon key). Nunca colocar `service_role` no browser.
4. Em Supabase > Authentication > URL Configuration, definir Site URL e Redirect URLs para `http://localhost:5173/**` e para o domínio final.
5. Em Authentication > Providers, configurar Google e Apple com as credenciais oficiais. Para Google, criar OAuth Web Client no Google Cloud Console e registar as origens e redirect URI indicadas pelo Supabase. Para Apple, criar Services ID, configurar domínio/return URL e chave no Apple Developer. A autenticação Apple na web exige uma conta Apple Developer e configuração de domínio.
6. Activar confirmação de e-mail e configurar SMTP próprio antes de abrir registos públicos.
7. Executar `npm install` e `npm run dev` para testar localmente; `npm run build` para validar a compilação.
8. Publicar o repositório no GitHub e importar no Vercel. Configurar as mesmas variáveis de ambiente no projecto Vercel e adicionar o domínio final às origens/redirects do Supabase, Google e Apple.
9. Antes do lançamento público: rever todas as políticas RLS, executar Security Advisor, configurar SMTP, domínio de envio, backups, monitorização, limites anti-abuso, termos, política de privacidade e canal de suporte.

## Comandos

```bash
npm install
cp .env.example .env.local
npm run dev
npm run build
```

No Windows PowerShell, use `Copy-Item .env.example .env.local` em vez de `cp`.

## OAuth Google e Apple

Os botões não simulam uma identidade: chamam `supabase.auth.signInWithOAuth()` e só abrem uma sessão depois do fornecedor confirmar a autenticação. Sem credenciais configuradas, o login social não estará activo. Apple OAuth web não devolve necessariamente o nome completo em logins posteriores; o onboarding deve permitir completar o perfil.

## Dados e confiança

- Não foram adicionados utilizadores, empresas, publicações, vagas, cursos ou bolsas fictícias.
- Anúncios públicos dependem de `approved_at` preenchido por um administrador. O papel de administrador deve ser atribuído de forma segura em `app_metadata` pelo servidor/console, nunca por um campo editável pelo próprio utilizador.
- O primeiro anúncio de uma organização cria uma entidade e associa o proprietário. A verificação documental da organização e a aprovação de anúncios continuam a exigir processo operacional de moderação antes de serem divulgados.
- Mensagens só podem ser consultadas por membros da conversa; os membros devem ser adicionados pelo fluxo seguro de criação de conversa.

## Limitações desta entrega

Este repositório é a base de aplicação integrada e preparada para configuração de produção, não um serviço já publicado. Não contém credenciais, domínio, projecto Supabase, conta Google Cloud, conta Apple Developer, conta Vercel, SMTP, nem verificação jurídica da empresa. Também é necessário completar o painel operacional de administração/moderação, o fluxo de criação de conversas/conexões e os testes de segurança/carga antes de anunciar disponibilidade pública. Nenhuma conta real ou vaga é criada automaticamente.

## Documentação oficial consultada

- Supabase React quickstart e plataforma backend: https://supabase.com/docs
- Supabase Realtime: https://supabase.com/docs/guides/realtime/subscribing-to-database-changes
- Supabase produção e segurança: https://supabase.com/docs/guides/security/production-checklist
- Google Identity Services / OAuth web: https://developers.google.com/identity/oauth2/web/guides/get-google-api-clientid
- Sign in with Apple via Supabase: https://supabase.com/docs/guides/auth/social-sign-in/auth-apple
