import { NextResponse, type NextRequest } from "next/server";
import { supabase } from "@/lib/supabase";
export async function GET(req: NextRequest) {
  const code = req.nextUrl.searchParams.get("code");
  const next = req.nextUrl.searchParams.get("next") === "/nova-senha" ? "/nova-senha" : "/painel";
  const ok = code && !(await (await supabase()).auth.exchangeCodeForSession(code)).error;
  return NextResponse.redirect(new URL(ok ? next : "/entrar?msg=Ligação inválida ou expirada.", req.url));
}
