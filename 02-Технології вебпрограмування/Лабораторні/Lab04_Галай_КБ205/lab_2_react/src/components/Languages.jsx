function Languages() {
  return (
    <section id="languages" className="scroll-mt-6">
      <h2 className="mb-4 border-b-2 border-amber-200 pb-2 text-2xl font-bold text-slate-900 dark:border-cyan-900/60 dark:text-slate-50">Мови</h2>
      <ul className="flex flex-wrap gap-3">
        <li className="rounded-lg border border-slate-200 bg-white px-4 py-2 shadow-sm transition hover:scale-105 hover:border-amber-400 dark:border-slate-700 dark:bg-slate-800 dark:hover:border-cyan-500">Українська — рідна</li>
        <li className="rounded-lg border border-slate-200 bg-white px-4 py-2 shadow-sm transition hover:scale-105 hover:border-amber-400 dark:border-slate-700 dark:bg-slate-800 dark:hover:border-cyan-500">Англійська — B2–C1</li>
        <li className="rounded-lg border border-slate-200 bg-white px-4 py-2 shadow-sm transition hover:scale-105 hover:border-amber-400 dark:border-slate-700 dark:bg-slate-800 dark:hover:border-cyan-500">Німецька — A1</li>
      </ul>
    </section>
  );
}

export default Languages;
