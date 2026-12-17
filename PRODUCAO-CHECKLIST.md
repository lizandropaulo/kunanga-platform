# Checklist de publicação — KUNANGA

## Contas e serviços a criar pelo proprietário
- [ ] Projecto Supabase (região próxima dos utilizadores iniciais; confirmar latência em Angola).
- [ ] Projecto Google Cloud e OAuth Client ID do tipo Web.
- [ ] Apple Developer Account e Services ID para Sign in with Apple na web.
- [ ] Repositório GitHub privado/público conforme a política da empresa.
- [ ] Projecto Vercel e domínio registado pela KUNANGA.
- [ ] Serviço SMTP com domínio de envio autenticado (SPF, DKIM e DMARC).

## Configuração de backend
- [ ] Executar a migração SQL em `supabase/migrations/0001_initial_schema.sql`.
- [ ] Confirmar que todas as tabelas expostas têm RLS e políticas revistas.
- [ ] Definir URL do site e URLs de retorno de autenticação no Supabase.
- [ ] Configurar Google e Apple em Authentication > Providers.
- [ ] Configurar SMTP e confirmação obrigatória de e-mail.
- [ ] Rever buckets e políticas de Storage; testar leitura de CV por utilizador diferente (deve falhar).
- [ ] Criar utilizador administrador e atribuir `app_metadata.role=admin` por ferramenta administrativa confiável.
- [ ] Criar processo de verificação documental das empresas e aprovação de anúncios.

## Configuração Google
1. Google Cloud Console > Google Auth Platform > Clients > Create Client > Web application.
2. Registar origens autorizadas (localhost e domínio de produção).
3. Configurar ecrã de consentimento, nome, logótipo, e-mail de suporte, domínio autorizado, homepage e políticas.
4. No Supabase, activar Google e inserir Client ID e Client Secret fornecidos pelo Google.
5. Copiar o Callback URL indicado pelo Supabase para os redirect URIs autorizados no Google.

## Configuração Apple
1. Apple Developer > Certificates, Identifiers & Profiles.
2. Registar domínio e Services ID; activar Sign in with Apple.
3. Configurar Return URL/Callback URL exactamente como indicado no painel Supabase.
4. Criar a chave Sign in with Apple e configurar Team ID, Key ID, Services ID e segredo no Supabase.
5. Testar primeira autenticação, autenticação subsequente e utilizador que oculta o e-mail.

## Publicação
- [ ] `npm run build` sem erros.
- [ ] Importar o repositório no Vercel e configurar variáveis VITE_SUPABASE_URL, VITE_SUPABASE_ANON_KEY e VITE_APP_URL.
- [ ] Adicionar domínio no Vercel e configurar DNS.
- [ ] Adicionar domínio final em Supabase, Google e Apple.
- [ ] Testar login, confirmação, recuperação, sessão, logout, upload, feed, likes, comentários, candidatura, chat e tema em dois dispositivos/contas.
- [ ] Rever política de privacidade, termos, cookies, retenção, direitos dos titulares e contacto de suporte com aconselhamento jurídico local.
- [ ] Fazer teste de carga, teste de abuso, revisão RLS e cópia de segurança antes de abrir registos.
