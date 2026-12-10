// Невеликі покращення інтерфейсу. Вбудовані скрипти заборонені політикою CSP,
// тому весь JavaScript лежить в окремому файлі.
document.addEventListener('DOMContentLoaded', () => {
  // підтвердження перед видаленням
  document.querySelectorAll('form.confirm').forEach((f) => {
    f.addEventListener('submit', (e) => {
      if (!window.confirm(f.dataset.confirm || 'Підтвердити дію?')) e.preventDefault();
    });
  });
  // бічна панель: згортання (комп'ютер) і висувне меню (телефон)
  const body = document.body;
  const remember = (v) => { document.cookie = 'sb=' + v + ';path=/;max-age=31536000;SameSite=Lax'; };
  document.querySelectorAll('.js-sb-toggle').forEach((b) => b.addEventListener('click', () => {
    const c = body.classList.toggle('sb-collapsed');
    remember(c ? '1' : '0');
  }));
  document.querySelectorAll('.js-sb-open').forEach((b) => b.addEventListener('click', () => body.classList.add('sb-open')));
  document.querySelectorAll('.js-sb-close').forEach((b) => b.addEventListener('click', () => body.classList.remove('sb-open')));
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape') body.classList.remove('sb-open'); });
  // кнопка «Друк» у звітах
  document.querySelectorAll('.js-print').forEach((b) => b.addEventListener('click', () => window.print()));
});
