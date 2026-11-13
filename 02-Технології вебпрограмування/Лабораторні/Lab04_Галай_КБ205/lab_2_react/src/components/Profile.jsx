function Profile() {
  return (
    <section id="profile" className="scroll-mt-6">
      <h2 className="mb-4 border-b-2 border-amber-200 pb-2 text-2xl font-bold text-slate-900 dark:border-cyan-900/60 dark:text-slate-50">Профіль</h2>
      <div className="space-y-3 rounded-xl border-l-4 border-amber-600 dark:border-cyan-500 bg-amber-50 p-5 leading-relaxed dark:bg-slate-800/60">
        <p>
          Студент спеціальності «Кібербезпека та програмування» з міцною базою в{' '}
          <strong className="font-semibold text-slate-900 dark:text-slate-50">C#</strong>, <strong className="font-semibold text-slate-900 dark:text-slate-50">Python</strong>, <strong className="font-semibold text-slate-900 dark:text-slate-50">C++</strong>, управлінні{' '}
          <strong className="font-semibold text-slate-900 dark:text-slate-50">SQL</strong>-базами даних та бекенд-розробці. Аналітичний та адаптивний,
          з практичним досвідом об'єктно-орієнтованого програмування, QA-тестування, використання ШІ-асистентів Claude та Gemini,
          виробництва цифрового медіаконтенту та самостійних технічних досліджень.
        </p>
        <p>
          Шукаю можливість застосувати різнобічний технічний набір навичок і сильні
          організаційні здібності в динамічному технологічному середовищі.
        </p>
      </div>
    </section>
  );
}

export default Profile;
