// Кожній групі навичок — свій акцентний колір (як у Лаб.4): amber/orange/yellow у світлій
// і cyan/sky/blue у темній темі; колір визначається порядковим номером групи.
// Tailwind бачить лише повні рядки класів, тому розділяємо їх на дві частини заздалегідь.
const [CARD_TOP, LIST_MARKER] = [
  [
    'border-t-amber-600 dark:border-t-cyan-500',
    'border-t-orange-500 dark:border-t-sky-500',
    'border-t-yellow-500 dark:border-t-blue-500',
  ],
  [
    'marker:text-amber-600 dark:marker:text-cyan-400',
    'marker:text-orange-500 dark:marker:text-sky-400',
    'marker:text-yellow-500 dark:marker:text-blue-400',
  ],
];

function Skills({ groups }) {
  return (
    <section id="skills" className="scroll-mt-6">
      <h2 className="mb-4 border-b-2 border-amber-200 pb-2 text-2xl font-bold text-slate-900 dark:border-cyan-900/60 dark:text-slate-50">Навички</h2>

      <div className="grid gap-4 md:grid-cols-3">
        {groups.map((group, i) => (
          <section
            key={group.id}
            className={`rounded-xl border border-t-4 border-slate-200 bg-slate-50 p-5 shadow-sm transition hover:-translate-y-0.5 hover:shadow-lg dark:border-slate-700 dark:bg-slate-800/60 ${CARD_TOP[i % CARD_TOP.length]}`}
          >
            <h3 className="mb-3 text-base font-semibold uppercase tracking-wide text-slate-900 dark:text-slate-50">
              {group.group}
            </h3>
            <ul className={`list-disc space-y-1.5 pl-5 text-sm ${LIST_MARKER[i % LIST_MARKER.length]}`}>
              {group.items.map((item) => (
                <li key={item}>{item}</li>
              ))}
            </ul>
          </section>
        ))}
      </div>
    </section>
  );
}

export default Skills;
