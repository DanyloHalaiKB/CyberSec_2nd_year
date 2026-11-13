// Кнопка ручного перемикання теми. Стан theme приходить з App через props,
// а зміна передається вгору викликом функції onToggle.
function ThemeToggle({ theme, onToggle }) {
  const isDark = theme === 'dark';

  return (
    <button
      type="button"
      onClick={onToggle}
      aria-pressed={isDark}
      className="flex items-center gap-2 rounded-full bg-white/15 px-4 py-1.5 text-sm font-medium transition hover:-translate-y-0.5 hover:bg-white hover:text-amber-900 dark:hover:text-cyan-900 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-white"
    >
      <span aria-hidden="true">{isDark ? '☀' : '🌙'}</span>
      <span>{isDark ? 'Денна тема' : 'Нічна тема'}</span>
    </button>
  );
}

export default ThemeToggle;
