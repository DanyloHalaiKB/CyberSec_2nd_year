import { useEffect, useState } from 'react';
import Header from './components/Header';
import Profile from './components/Profile';
import Experience from './components/Experience';
import Education from './components/Education';
import Skills from './components/Skills';
import Languages from './components/Languages';
import Projects from './components/Projects';
import Reviews from './components/Reviews';
import ContactForm from './components/ContactForm';
import ThemeToggle from './components/ThemeToggle';
import Footer from './components/Footer';
import { cv } from './data/cv';

const DAY_START = 7;   // 07:00
const DAY_END = 21;    // 21:00

/** Денна тема з 07:00 до 21:00, нічна — в усі інші години. */
function themeByTime() {
  const hours = new Date().getHours();
  return hours >= DAY_START && hours < DAY_END ? 'light' : 'dark';
}

function App() {
  // Ручний вибір живе в sessionStorage (до закриття вкладки), тому при
  // кожному новому візиті знову працює автоматика за часом доби.
  // Початкове значення обчислюється один раз (ліниво) під час першого рендеру.
  const [theme, setTheme] = useState(() => sessionStorage.getItem('themeManual') || themeByTime());

  // Автоматичне перемикання: перевіряємо час при завантаженні та раз на хвилину,
  // доки користувач не обрав тему кнопкою. Функція очищення зупиняє таймер.
  useEffect(() => {
    const check = () => {
      if (!sessionStorage.getItem('themeManual')) setTheme(themeByTime());
    };
    check();
    const id = setInterval(check, 60_000);
    return () => clearInterval(id);
  }, []);

  // Застосування теми: клас dark на <body> вмикає варіанти dark: у Tailwind
  // та перевизначає кольорові токени (--color-brand тощо) з index.css.
  useEffect(() => {
    document.body.classList.toggle('dark', theme === 'dark');
  }, [theme]);

  function toggleTheme() {
    const next = theme === 'dark' ? 'light' : 'dark';
    sessionStorage.setItem('themeManual', next);
    setTheme(next);
  }

  return (
    <div className="min-h-screen bg-slate-100 px-3 py-6 font-display text-slate-800 transition-colors sm:px-6 sm:py-10 dark:bg-slate-950 dark:text-slate-100">
      <div className="mx-auto max-w-5xl overflow-hidden rounded-2xl bg-white shadow-xl ring-1 ring-slate-200 dark:bg-slate-900 dark:ring-slate-800">
        <Header name={cv.name} role={cv.role} contacts={cv.contacts}>
          <ThemeToggle theme={theme} onToggle={toggleTheme} />
        </Header>

        <main className="space-y-10 p-6 sm:p-10">
          <Profile paragraphs={cv.profile} />
          <Experience jobs={cv.experience} />
          <Education items={cv.education} />
          <Skills groups={cv.skills} />
          <Languages items={cv.languages} />
          <Projects items={cv.projects} />
          <Reviews />
        </main>

        <Footer contacts={cv.contacts} />
      </div>

      {/* Модальне вікно рендериться поверх усього через fixed inset-0 */}
      <ContactForm />
    </div>
  );
}

export default App;
