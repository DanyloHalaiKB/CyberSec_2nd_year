import { useEffect, useState } from 'react';

// Номер варіанта = номер поста в JSONPlaceholder
const VARIANT = 7;
const API_URL = `https://jsonplaceholder.typicode.com/posts/${VARIANT}/comments`;

function Reviews() {
  // useState зберігає дані МІЖ рендерами. Звичайна змінна обнулилася б
  // при кожному перемальовуванні компонента, і список зник би.
  const [comments, setComments] = useState([]);
  const [status, setStatus] = useState('loading'); // loading | ready | error
  const [error, setError] = useState('');

  // Порожній масив залежностей => ефект виконається РІВНО ОДИН раз при монтуванні.
  useEffect(() => {
    // ignore захищає від оновлення стану вже демонтованого компонента
    let ignore = false;

    async function fetchComments() {
      try {
        const response = await fetch(API_URL);
        if (!response.ok) throw new Error(`HTTP ${response.status}`);

        const data = await response.json();
        if (ignore) return;

        setComments(data);      // порядок отримання зберігаємо, не сортуємо
        setStatus('ready');
      } catch (err) {
        if (ignore) return;
        setError(err.message);
        setStatus('error');
      }
    }

    fetchComments();

    return () => {
      ignore = true;            // функція очищення
    };
  }, []);

  return (
    <section id="reviews" className="scroll-mt-6">
      <h2 className="mb-4 border-b-2 border-amber-200 pb-2 text-2xl font-bold text-slate-900 dark:border-cyan-900/60 dark:text-slate-50">
        Відгуки попередніх роботодавців
      </h2>
      <p className="mb-4 text-sm text-slate-500 dark:text-slate-400">
        Джерело: <code className="rounded bg-amber-50 px-1 dark:bg-slate-800">posts/{VARIANT}/comments</code>
      </p>

      {/* Умовний рендеринг через оператор && */}
      {status === 'loading' && (
        <p className="text-slate-500 dark:text-slate-400">Завантаження відгуків…</p>
      )}

      {status === 'error' && (
        <p className="text-red-600 dark:text-red-400">Не вдалося завантажити відгуки: {error}</p>
      )}

      {status === 'ready' && (
        <div className="grid gap-4 md:grid-cols-2">
          {comments.map((comment, index) => (
            <article
              key={comment.id}
              className="rounded-xl border border-t-4 border-slate-200 border-t-amber-600 bg-slate-50 p-5 shadow-sm transition hover:-translate-y-0.5 hover:shadow-lg dark:border-slate-700 dark:border-t-cyan-500 dark:bg-slate-800/60"
            >
              <h3 className="text-sm font-semibold text-slate-900 dark:text-slate-50">
                {index + 1}. {comment.name}
              </h3>
              <a
                href={`mailto:${comment.email}`}
                className="text-xs text-slate-500 underline-offset-4 hover:underline dark:text-slate-400"
              >
                {comment.email}
              </a>
              <p className="mt-2 text-sm">{comment.body}</p>
            </article>
          ))}
        </div>
      )}
    </section>
  );
}

export default Reviews;
