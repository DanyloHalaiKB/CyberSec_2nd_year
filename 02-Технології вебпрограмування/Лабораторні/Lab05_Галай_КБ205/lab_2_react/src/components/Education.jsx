function Education({ items }) {
  return (
    <section id="education" className="scroll-mt-6">
      <h2 className="mb-4 border-b-2 border-amber-200 pb-2 text-2xl font-bold text-slate-900 dark:border-cyan-900/60 dark:text-slate-50">Освіта</h2>

      <div className="flex flex-col gap-4">
        {items.map((item) => (
          <article key={item.id} className="rounded-xl border border-l-4 border-slate-200 border-l-amber-600 bg-slate-50 p-5 shadow-sm transition hover:-translate-y-0.5 hover:shadow-lg dark:border-slate-700 dark:border-l-cyan-500 dark:bg-slate-800/60">
            <h3 className="text-lg font-semibold text-slate-900 dark:text-slate-100">{item.degree}</h3>
            <p className="mt-1">
              <a
                className="font-medium text-amber-700 underline-offset-4 hover:underline dark:text-cyan-400"
                href={item.url}
                target="_blank"
                rel="noopener noreferrer"
              >
                {item.school}
              </a>
            </p>
            <p className="text-sm text-slate-500 dark:text-slate-400">
              {item.period}, {item.location}
            </p>
            <ul className="mt-3 list-disc space-y-1.5 pl-5 marker:text-amber-600 dark:marker:text-cyan-400">
              {item.points.map((point, i) => (
                <li key={i}>{point}</li>
              ))}
            </ul>
          </article>
        ))}
      </div>
    </section>
  );
}

export default Education;
