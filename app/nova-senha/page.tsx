import { newPassword } from "../entrar/actions";
export default function Page() {
  return <main className="mx-auto max-w-sm p-5"><form action={newPassword} className="space-y-3">
    <h1 className="text-2xl font-black">Nova palavra-passe</h1>
    <input name="password" type="password" aria-label="Nova palavra-passe" minLength={8} required />
    <button>Guardar</button>
  </form></main>;
}
