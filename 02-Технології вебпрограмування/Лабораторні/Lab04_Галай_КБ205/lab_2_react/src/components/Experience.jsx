function Experience() {
  return (
    <section id="experience" className="scroll-mt-6">
      <h2 className="mb-4 border-b-2 border-amber-200 pb-2 text-2xl font-bold text-slate-900 dark:border-cyan-900/60 dark:text-slate-50">Досвід роботи</h2>

      <article className="mb-4 rounded-xl border border-l-4 border-slate-200 border-l-amber-600 dark:border-l-cyan-500 bg-slate-50 p-5 shadow-sm transition hover:-translate-y-0.5 hover:shadow-lg dark:border-slate-700 dark:bg-slate-800/60">
        <h3 className="text-lg font-semibold text-slate-900 dark:text-slate-100">Менеджер — продаж автомобілів та контент-менеджмент</h3>
        <p className="mt-1 text-sm text-slate-500 dark:text-slate-400"><time dateTime="2023">2023</time> – дотепер, Львів, Україна</p>
        <ul className="mt-3 list-disc space-y-1.5 pl-5 marker:text-amber-600 dark:marker:text-cyan-400">
          <li>Ведення повного циклу продажу автомобілів на майданчику із застосуванням
              глибоких знань автомобільної інженерії та європейських платформ.</li>
          <li>Керування створенням контенту та стратегіями цифрового маркетингу:
              виробництво мультимедійного контенту для показу автопарку й підвищення
              залученості покупців.</li>
        </ul>
      </article>

      <article className="mb-4 rounded-xl border border-l-4 border-slate-200 border-l-amber-600 dark:border-l-cyan-500 bg-slate-50 p-5 shadow-sm transition hover:-translate-y-0.5 hover:shadow-lg dark:border-slate-700 dark:bg-slate-800/60">
        <h3 className="text-lg font-semibold text-slate-900 dark:text-slate-100">Фотограф та спеціаліст із цифрових медіа</h3>
        <p className="mt-1 text-sm text-slate-500 dark:text-slate-400"><time dateTime="2022-10">Жовтень 2022</time> – дотепер, Львів, Україна</p>
        <ul className="mt-3 list-disc space-y-1.5 pl-5 marker:text-amber-600 dark:marker:text-cyan-400">
          <li>Професійні фотопослуги на фрилансі понад 3,5 роки: корпоративна та
              lifestyle-зйомка для десятків клієнтів.</li>
          <li>Зйомка у високій роздільності на професійних бездзеркальних системах
              Lumix DC-G97H та Sony A7 II.</li>
          <li>Постобробка, кольорокорекція та оптимізація експорту в DaVinci Resolve.</li>
        </ul>
      </article>

      <article className="mb-4 rounded-xl border border-l-4 border-slate-200 border-l-amber-600 dark:border-l-cyan-500 bg-slate-50 p-5 shadow-sm transition hover:-translate-y-0.5 hover:shadow-lg dark:border-slate-700 dark:bg-slate-800/60">
        <h3 className="text-lg font-semibold text-slate-900 dark:text-slate-100">QA-тестувальник (Quality Assurance)</h3>
        <ul className="mt-3 list-disc space-y-1.5 pl-5 marker:text-amber-600 dark:marker:text-cyan-400">
          <li>Тестування програмного забезпечення: перевірка роботи за сценаріями та порівняння фактичного результату з очікуваним.</li>
          <li>Фіксація та опис виявлених дефектів для команди розробки.</li>
        </ul>
      </article>
    </section>
  );
}

export default Experience;
