import "./globals.css";
export const metadata = { title: "KUNANGA — Emprego e oportunidades", description: "Vagas, estágios, bolsas e formações em Angola.", icons: { icon: "/logo.jpg" } };
export default function Layout({ children }: { children: React.ReactNode }) {
  return <html lang="pt-AO"><body>
    <header className="flex items-center justify-between bg-black px-5 py-2">
      <a href="/"><img src="/logo.jpg" alt="KUNANGA" className="h-16" /></a>
      <a href="/entrar" className="font-bold text-sol">Entrar</a>
    </header>
    {children}
  </body></html>;
}
