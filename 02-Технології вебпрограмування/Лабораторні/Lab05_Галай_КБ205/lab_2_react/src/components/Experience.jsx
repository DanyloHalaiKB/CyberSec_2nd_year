function Experience({ jobs }) {
  return (
    <section id="experience" className="scroll-mt-6">
      <h2 className="mb-4 border-b-2 border-amber-200 pb-2 text-2xl font-bold text-slate-900 dark:border-cyan-900/60 dark:text-slate-50">Досвід роботи</h2>

      <div className="flex flex-col gap-4">
        {jobs.map((job) => (
          <article key={job.id} className="rounded-xl border border-l-4 border-slate-200 border-l-amber-600 bg-slate-50 p-5 shadow-sm transition hover:-translate-y-0.5 hover:shadow-lg dark:border-slate-700 dark:border-l-cyan-500 dark:bg-slate-800/60">
            <h3 className="text-lg font-semibold text-slate-900 dark:text-slate-100">{job.title}</h3>
            {job.period && (
              <p className="mt-1 text-sm text-slate-500 dark:text-slate-400">
                {job.period}
                {job.location && `, ${job.location}`}
              </p>
            )}
            <ul className="mt-3 list-disc space-y-1.5 pl-5 marker:text-amber-600 dark:marker:text-cyan-400">
              {job.points.map((point, i) => (
                <li key={i}>{point}</li>
              ))}
            </ul>
          </article>
        ))}
      </div>
    </section>
  );
}

export default Experience;
