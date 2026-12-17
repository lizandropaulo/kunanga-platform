import { supabase } from './supabase';
export async function signInWithProvider(provider: 'google'|'apple') {
  if (!supabase) throw new Error('A plataforma ainda não está ligada ao Supabase. Configure as variáveis de ambiente.');
  const { error } = await supabase.auth.signInWithOAuth({ provider, options: { redirectTo: `${window.location.origin}/auth/callback` } });
  if (error) throw error;
}
export async function signUp(email: string, password: string, fullName: string, accountType: 'candidate'|'organization', organizationName?: string) {
  if (!supabase) throw new Error('Configure primeiro a ligação ao servidor.');
  const { data, error } = await supabase.auth.signUp({ email, password, options: { data: { full_name: fullName, account_type: accountType, organization_name: organizationName || '' }, emailRedirectTo: `${window.location.origin}/auth/callback` } });
  if (error) throw error;
  return data;
}
export async function signIn(email: string, password: string) {
  if (!supabase) throw new Error('Configure primeiro a ligação ao servidor.');
  const { error } = await supabase.auth.signInWithPassword({ email, password }); if (error) throw error;
}
