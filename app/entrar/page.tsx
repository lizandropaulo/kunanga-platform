import { login, register, recover } from "./actions";
export default async function Entrar({ searchParams }: { searchParams: Promise<{ msg?: string }> }) {
  const { msg } = await searchParams;
  return <main className="mx-auto grid max-w-3xl gap-10 p-5 md:grid-cols-2">
    {msg && <p role="status" className="border-l-4 border-brasa p-3 md:col-span-2">{msg.slice(0, 160)}</p>}
    <form action={login} className="space-y-3">
      <h1 className="text-2xl font-black">Entrar</h1>
      <input name="email" type="email" aria-label="Email" placeholder="Email" required />
      <input name="password" type="password" aria-label="Palavra-passe" placeholder="Palavra-passe" />
      <button>Entrar</button>
      <button formAction={recover} className="!bg-white underline">Recuperar palavra-passe</button>
    </form>
    <form action={register} className="space-y-3">
      <h2 className="text-2xl font-black">Criar conta</h2>
      <input name="name" aria-label="Nome" placeholder="Nome completo ou da empresa" required />
      <select name="role" aria-label="Tipo de conta"><option value="candidate">Candidato</option><option value="company">Empresa ou instituição</option></select>
      <input name="email" type="email" aria-label="Email" placeholder="Email" required />
      <input name="password" type="password" aria-label="Palavra-passe" placeholder="Palavra-passe (mín. 8)" minLength={8} required />
      <button>Criar conta</button>
    </form>
  </main>;
}
