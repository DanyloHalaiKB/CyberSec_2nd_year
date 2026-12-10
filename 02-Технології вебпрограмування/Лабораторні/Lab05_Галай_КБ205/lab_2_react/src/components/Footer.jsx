import { useEffect, useState } from 'react';

const STORAGE_KEY = 'systemInfo';
// Подія, якою кнопка у підвалі просить ContactForm відкрити модальне вікно
const OPEN_CONTACT_EVENT = 'open-contact-modal';

function Footer({ contacts }) {
  const [info, setInfo] = useState({});

  // useEffect із порожнім масивом залежностей = componentDidMount:
  // код виконується ОДИН раз після монтування компонента, коли
  // об'єкти navigator і screen вже точно доступні.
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

    // і одразу читаємо назад — щоб у JSX потрапили саме збережені дані
    setInfo(JSON.parse(localStorage.getItem(STORAGE_KEY)));
  }, []);

  const year = new Date().getFullYear();

  return (
    <footer className="bg-slate-900 p-6 text-sm text-slate-300 sm:px-10 dark:bg-black">
      <h2 className="mb-2 text-base font-semibold text-white">Контакти</h2>
      <p>
        <a
          className="text-amber-300 underline-offset-4 hover:text-white hover:underline dark:text-cyan-300"
          href={`mailto:${contacts.email}`}
        >
          {contacts.email}
        </a>{' '}
        ·{' '}
        <a
          className="text-amber-300 underline-offset-4 hover:text-white hover:underline dark:text-cyan-300"
          href={`tel:${contacts.phoneHref}`}
        >
          {contacts.phone}
        </a>
      </p>
      <p className="mt-2">
        <button
          type="button"
          onClick={() => window.dispatchEvent(new Event(OPEN_CONTACT_EVENT))}
          className="cursor-pointer rounded-full border border-amber-300 px-4 py-1 text-amber-300 transition duration-200 hover:-translate-y-0.5 hover:bg-amber-300 hover:text-slate-900 hover:shadow-lg dark:border-cyan-300 dark:text-cyan-300 dark:hover:bg-cyan-300"
        >
          Зворотний зв'язок
        </button>
      </p>

      <section className="mt-4 rounded-xl border border-dashed border-slate-600 p-4">
        <h2 className="mb-2 text-xs font-semibold uppercase tracking-widest text-slate-400">
          Системна інформація (з localStorage)
        </h2>
        <dl className="grid grid-cols-[minmax(110px,200px)_1fr] gap-x-4 gap-y-1 text-xs">
          {Object.entries(info).map(([key, value]) => (
            <div key={key} className="contents">
              <dt className="font-semibold text-slate-400">{key}</dt>
              <dd className="break-words text-slate-300">{String(value)}</dd>
            </div>
          ))}
        </dl>
      </section>

      <p className="mt-3">
        <small className="text-slate-400">
          &copy; {year} Danylo Halai. Лабораторна робота №5, НУ «Львівська політехніка».
        </small>
      </p>
      <p className="mt-2">
        <a className="font-medium text-amber-300 hover:text-white dark:text-cyan-300" href="#top">
          Нагору ↑
        </a>
      </p>
    </footer>
  );
}

export default Footer;
