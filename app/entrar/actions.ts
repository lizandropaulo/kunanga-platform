"use server";
import { redirect } from "next/navigation";
import { headers } from "next/headers";
import { supabase } from "@/lib/supabase";
const back = (m: string): never => redirect("/entrar?msg=" + encodeURIComponent(m));
const text = (f: FormData, k: string) => String(f.get(k) ?? "").trim();
const site = async () => (await headers()).get("origin")!;
export async function login(f: FormData) {
  const db = await supabase();
  const { error } = await db.auth.signInWithPassword({ email: text(f, "email"), password: String(f.get("password")) });
  if (error) back("Não foi possível entrar. Verifique o email, a palavra-passe e a confirmação da conta.");
  redirect("/painel");
}
export async function register(f: FormData) {
  const password = String(f.get("password"));
  if (password.length < 8) back("A palavra-passe precisa de pelo menos 8 caracteres.");
  const db = await supabase();
  const { error } = await db.auth.signUp({ email: text(f, "email"), password, options: {
    data: { full_name: text(f, "name"), role: text(f, "role") },
    emailRedirectTo: (await site()) + "/auth/confirm" } });
  back(error ? "Não foi possível criar a conta. Tente novamente." : "Consulte o seu email para confirmar a conta.");
}
export async function recover(f: FormData) {
  const db = await supabase();
  await db.auth.resetPasswordForEmail(text(f, "email"), { redirectTo: (await site()) + "/auth/confirm?next=/nova-senha" });
  back("Se o email estiver registado, receberá uma ligação de recuperação.");
}
export async function newPassword(f: FormData) {
  const db = await supabase();
  const { error } = await db.auth.updateUser({ password: String(f.get("password")) });
  if (error) back("Não foi possível alterar a palavra-passe.");
  redirect("/painel");
}
export async function logout() {
  await (await supabase()).auth.signOut();
  redirect("/");
}
