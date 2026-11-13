import { useEffect, useState } from 'react';

const MODAL_DELAY_MS = 60_000;       // 1 хвилина
const DISMISSED_KEY = 'modalDismissed';
const EXIT_MS = 300;                  // має збігатися з duration-300 нижче
const OPEN_CONTACT_EVENT = 'open-contact-modal'; // той самий рядок, що у Footer.jsx

// Ендпойнт форми на formspree.io (за методичкою — лише для навчальних цілей)
const FORMSPREE_ENDPOINT = 'https://formspree.io/f/maeqrpvq';

const inputClass =
  'w-full rounded-md border border-slate-300 bg-white p-2 text-sm transition hover:border-amber-600 focus:border-amber-600 focus:outline-2 focus:outline-amber-600 dark:hover:border-cyan-400 dark:focus:border-cyan-400 dark:focus:outline-cyan-400 dark:border-slate-600 dark:bg-slate-800';

function ContactForm() {
  const [isOpen, setIsOpen] = useState(false);
  // isRendered — чи є вікно в DOM; shown — чи грає «відкрита» анімація.
  // Окремо від isOpen, щоб вікно встигало плавно зникнути перед демонтуванням.
  const [isRendered, setIsRendered] = useState(false);
  const [shown, setShown] = useState(false);
  const [formError, setFormError] = useState('');

  // Таймер відкриття. Якщо користувач уже закривав вікно в цій сесії
  // (sessionStorage), таймер взагалі не запускаємо. У функції очищення
  // знімаємо таймер, щоб не було витоку після демонтування компонента.
  useEffect(() => {
    if (sessionStorage.getItem(DISMISSED_KEY) === 'true') return;

    // Прапорець перевіряємо ще й у момент спрацювання: користувач міг закрити
    // вікно (відкрите вручну з підвалу) раніше, ніж минула хвилина.
    const timerId = setTimeout(() => {
      if (sessionStorage.getItem(DISMISSED_KEY) !== 'true') setIsOpen(true);
    }, MODAL_DELAY_MS);
    return () => clearTimeout(timerId);
  }, []);

  // Ручне відкриття: кнопка «Зворотний зв'язок» у підвалі шле подію на window.
  // На прапорець DISMISSED_KEY це не впливає — вручну вікно можна відкривати завжди.
  useEffect(() => {
    const open = () => setIsOpen(true);
    window.addEventListener(OPEN_CONTACT_EVENT, open);
    return () => window.removeEventListener(OPEN_CONTACT_EVENT, open);
  }, []);

  // Анімація появи/зникнення: розмиття фону й прозорість змінюються плавно
  useEffect(() => {
    if (isOpen) {
      setIsRendered(true);
      const raf = requestAnimationFrame(() => requestAnimationFrame(() => setShown(true)));
      return () => cancelAnimationFrame(raf);
    }
    setShown(false);
    const timerId = setTimeout(() => setIsRendered(false), EXIT_MS);
    return () => clearTimeout(timerId);
  }, [isOpen]);

  // Закриття клавішею Escape (лише поки вікно відкрите)
  useEffect(() => {
    if (!isOpen) return;

    const onKeyDown = (event) => {
      if (event.key === 'Escape') close();
    };
    document.addEventListener('keydown', onKeyDown);
    return () => document.removeEventListener('keydown', onKeyDown);
  }, [isOpen]);

  function close() {
    setIsOpen(false);
    sessionStorage.setItem(DISMISSED_KEY, 'true');
  }

  // Поки ендпойнт Formspree не підставлений, форму не надсилаємо
  function handleSubmit(event) {
    if (FORMSPREE_ENDPOINT.includes('ВАШ_ЕНДПОЙНТ')) {
      event.preventDefault();
      setFormError('Форма не надіслана: у FORMSPREE_ENDPOINT ще стоїть заглушка. Підставте ендпойнт із formspree.io.');
    }
  }

  // Умовний рендеринг: поки вікно не потрібне (і анімація зникнення завершена) — нічого не рендеримо
  if (!isRendered) return null;

  return (
    <div className="fixed inset-0 z-50 grid place-items-center p-4">
      <div
        className={`absolute inset-0 transition-[background-color,backdrop-filter] duration-300 motion-reduce:transition-none ${
          shown ? 'bg-black/60 backdrop-blur-[6px]' : 'bg-black/0 backdrop-blur-none'
        }`}
        onClick={close}
        aria-hidden="true"
      />

      <div
        role="dialog"
        aria-modal="true"
        aria-labelledby="contact-title"
        className={`relative max-h-full w-full max-w-md overflow-y-auto rounded-2xl bg-white p-6 shadow-2xl transition duration-300 motion-reduce:transition-none dark:bg-slate-900 ${
          shown ? 'translate-y-0 scale-100 opacity-100' : 'translate-y-3 scale-95 opacity-0'
        }`}
      >
        <button
          type="button"
          onClick={close}
          aria-label="Закрити"
          className="absolute right-3 top-3 h-8 w-8 rounded-full text-xl leading-none text-slate-400 transition duration-200 hover:rotate-90 hover:bg-amber-50 hover:text-amber-800 dark:hover:bg-slate-800 dark:hover:text-cyan-300"
        >
          &times;
        </button>

        <h2 id="contact-title" className="text-xl font-semibold text-slate-900 dark:text-slate-50">
          Зворотний зв'язок
        </h2>
        <p className="mt-1 text-sm text-slate-500 dark:text-slate-400">
          Маєте питання чи пропозицію щодо співпраці? Напишіть мені.
        </p>

        <form action={FORMSPREE_ENDPOINT} method="POST" onSubmit={handleSubmit} className="mt-4 flex flex-col gap-3">
          <div>
            <label htmlFor="name" className="mb-1 block text-sm font-semibold">Ім'я *</label>
            <input id="name" name="name" type="text" required minLength={2} maxLength={60} placeholder="Данило" className={inputClass} />
          </div>

          <div>
            <label htmlFor="email" className="mb-1 block text-sm font-semibold">Email *</label>
            <input id="email" name="email" type="email" required maxLength={120} placeholder="you@example.com" className={inputClass} />
          </div>

          <div>
            <label htmlFor="phone" className="mb-1 block text-sm font-semibold">Номер телефону</label>
            <input id="phone" name="phone" type="tel" maxLength={30} placeholder="+380 (68) 000-00-00" className={inputClass} />
          </div>

          <div>
            <label htmlFor="message" className="mb-1 block text-sm font-semibold">Повідомлення *</label>
            <textarea id="message" name="message" rows={4} required maxLength={1000} placeholder="Ваше повідомлення…" className={`${inputClass} resize-y`} />
          </div>

          <button
            type="submit"
            className="rounded-md bg-amber-700 px-4 py-2 font-semibold text-white transition duration-200 hover:-translate-y-0.5 hover:bg-amber-800 hover:shadow-lg active:translate-y-0 active:shadow-none dark:bg-cyan-500 dark:text-slate-900 dark:hover:bg-cyan-400"
          >
            Надіслати
          </button>

          {formError && <p role="status" className="text-sm text-red-600 dark:text-red-400">{formError}</p>}
        </form>
      </div>
    </div>
  );
}

export default ContactForm;
