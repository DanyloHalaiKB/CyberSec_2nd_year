function Skills() {
  return (
    <section id="skills" className="scroll-mt-6">
      <h2 className="mb-4 border-b-2 border-amber-200 pb-2 text-2xl font-bold text-slate-900 dark:border-cyan-900/60 dark:text-slate-50">Навички</h2>

      <div className="grid gap-4 md:grid-cols-3">
        <section className="rounded-xl border border-t-4 border-slate-200 border-t-amber-600 dark:border-t-cyan-500 bg-slate-50 p-5 shadow-sm transition hover:-translate-y-0.5 hover:shadow-lg dark:border-slate-700 dark:bg-slate-800/60">
          <h3 className="mb-3 text-base font-semibold uppercase tracking-wide text-slate-900 dark:text-slate-50">Комп'ютерні та ІТ-навички</h3>
          <ul className="list-disc space-y-1.5 pl-5 text-sm marker:text-amber-600 dark:marker:text-cyan-400">
            <li>C#, Python, C++, SQL</li>
            <li>Бекенд-розробка, написання макросів і скриптів</li>
            <li>Об'єктно-орієнтоване програмування (ООП)</li>
            <li>Інтеграція ШІ у робочі процеси</li>
            <li>Використання ШІ-асистентів Claude та Gemini в різних сферах</li>
            <li>Тестування програмного забезпечення (QA)</li>
            <li>Дискретна та вища математика</li>
          </ul>
        </section>

        <section className="rounded-xl border border-t-4 border-slate-200 border-t-orange-500 dark:border-t-sky-500 bg-slate-50 p-5 shadow-sm transition hover:-translate-y-0.5 hover:shadow-lg dark:border-slate-700 dark:bg-slate-800/60">
          <h3 className="mb-3 text-base font-semibold uppercase tracking-wide text-slate-900 dark:text-slate-50">Креативні навички</h3>
          <ul className="list-disc space-y-1.5 pl-5 text-sm marker:text-orange-500 dark:marker:text-sky-400">
            <li>Adobe Lightroom Classic</li>
            <li>Adobe Photoshop</li>
            <li>CapCut</li>
            <li>DaVinci Resolve</li>
          </ul>
        </section>

        <section className="rounded-xl border border-t-4 border-slate-200 border-t-yellow-500 dark:border-t-blue-500 bg-slate-50 p-5 shadow-sm transition hover:-translate-y-0.5 hover:shadow-lg dark:border-slate-700 dark:bg-slate-800/60">
          <h3 className="mb-3 text-base font-semibold uppercase tracking-wide text-slate-900 dark:text-slate-50">Технічні дослідження</h3>
          <ul className="list-disc space-y-1.5 pl-5 text-sm marker:text-yellow-500 dark:marker:text-blue-400">
            <li>Автоматизація систем</li>
            <li>Діагностика апаратного забезпечення</li>
            <li>Складні специфікації автомобільної інженерії (європейські платформи)</li>
          </ul>
        </section>
      </div>
    </section>
  );
}

export default Skills;
