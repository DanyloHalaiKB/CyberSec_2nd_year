import { useEffect, useState } from 'react';

const STORAGE_KEY = 'systemInfo';
// Подія, якою кнопка у підвалі просить ContactForm відкрити модальне вікно
const OPEN_CONTACT_EVENT = 'open-contact-modal';

function Footer() {
  // Усі пари ключ/значення з localStorage для відображення
  const [rows, setRows] = useState([]);

  // useEffect з порожнім масивом залежностей = componentDidMount:
  // код виконується ОДИН раз після монтування компонента.
  useEffect(() => {
    const data = {
      'User Agent': navigator.userAgent,
      'Платформа': navigator.platform,
      'Мова': navigator.language,
      'Ядер процесора': navigator.hardwareConcurrency ?? 'невідомо',
      'Онлайн': navigator.onLine ? 'так' : 'ні',
      'Екран': `${screen.width}×${screen.height}`,
      'Часовий пояс': Intl.DateTimeFormat().resolvedOptions().timeZone,
      'Збережено': new Date().toLocaleString('uk-UA'),
    };

    // localStorage зберігає лише рядки → серіалізуємо об'єкт
    localStorage.setItem(STORAGE_KEY, JSON.stringify(data));

    // Зчитуємо назад УСЕ, що лежить у localStorage, і готуємо для виводу
    const result = [];
    for (let i = 0; i < localStorage.length; i++) {
      const key = localStorage.key(i);
      const raw = localStorage.getItem(key);
      try {
        const parsed = JSON.parse(raw);
        if (parsed && typeof parsed === 'object') {
          Object.entries(parsed).forEach(([field, value]) => result.push([`${key} → ${field}`, value]));
          continue;
        }
      } catch {
        // значення не JSON — виводимо як є
      }
      result.push([key, raw]);
    }
    setRows(result);
  }, []);

  return (
    <footer className="bg-slate-900 p-6 text-sm text-slate-300 sm:px-10 dark:bg-black">
      <h2 className="mb-2 text-base font-semibold text-white">Контакти</h2>
      <p>
        <a className="text-amber-300 dark:text-cyan-300 underline-offset-4 hover:text-white hover:underline" href="mailto:danylo.galai@gmail.com">danylo.galai@gmail.com</a> ·{' '}
        <a className="text-amber-300 dark:text-cyan-300 underline-offset-4 hover:text-white hover:underline" href="tel:+380686812966">+380 (68) 681-29-66</a>
      </p>
      <p className="mt-2">
        <button
          type="button"
          onClick={() => window.dispatchEvent(new Event(OPEN_CONTACT_EVENT))}
          className="cursor-pointer rounded-full border border-amber-300 dark:border-cyan-300 px-4 py-1 text-amber-300 dark:text-cyan-300 transition duration-200 hover:-translate-y-0.5 hover:bg-amber-300 dark:hover:bg-cyan-300 hover:text-slate-900 hover:shadow-lg"
        >
          Зворотний зв'язок
        </button>
      </p>

      <section className="mt-4 rounded-xl border border-dashed border-slate-600 p-4">
        <h2 className="mb-2 text-xs font-semibold uppercase tracking-widest text-slate-400">
          Системна інформація — localStorage
        </h2>
        <dl className="grid grid-cols-[minmax(110px,200px)_1fr] gap-x-4 gap-y-1 text-xs">
          {rows.map(([key, value]) => (
            <div key={key} className="contents">
              <dt className="font-semibold text-slate-400">{key}</dt>
              <dd className="break-words text-slate-300">{String(value)}</dd>
            </div>
          ))}
        </dl>
      </section>

      <p className="mt-3"><small className="text-slate-400">&copy; 2026 Danylo Halai. Лабораторна робота №4, НУ «Львівська політехніка».</small></p>
      <p className="mt-2"><a className="font-medium text-amber-300 dark:text-cyan-300 hover:text-white" href="#top">Нагору ↑</a></p>
    </footer>
  );
}

export default Footer;
