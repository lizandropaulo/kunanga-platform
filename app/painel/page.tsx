import { supabase } from "@/lib/supabase";
import { logout } from "../entrar/actions";
export default async function Painel() {
  const db = await supabase();
  const { data: { user } } = await db.auth.getUser();
  const { data: p } = await db.from("profiles").select("full_name, role").eq("id", user!.id).single();
  const kind = { candidate: "candidato", company: "empresa", admin: "administrador" }[p?.role as "candidate"] ?? "utilizador";
  return <main className="mx-auto max-w-3xl space-y-4 p-5">
    <h1 className="text-3xl font-black">Olá, {p?.full_name}</h1>
    <p>Painel de {kind}. As oportunidades e candidaturas chegam nas próximas fases.</p>
    <form action={logout}><button>Terminar sessão</button></form>
  </main>;
}
