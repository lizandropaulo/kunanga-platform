# KUNANGA
1. Crie um projecto em supabase.com. No SQL Editor, execute supabase/migrations/0001_base.sql.
2. Copie .env.example para .env.local e preencha com o Project URL e a Publishable key (Project Settings > API Keys). Nunca use a chave secreta.
3. Em Authentication > URL Configuration, defina o Site URL e adicione http://localhost:3000/** e https://SEU-DOMINIO/** aos Redirect URLs.
4. `npm install` e `npm run dev`.
5. Envie para o GitHub, importe na Vercel e configure as mesmas duas variáveis.
