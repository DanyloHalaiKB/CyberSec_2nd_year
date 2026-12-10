const NAV = [
  { href: '#profile', label: 'Профіль' },
  { href: '#experience', label: 'Досвід роботи' },
  { href: '#education', label: 'Освіта' },
  { href: '#skills', label: 'Навички' },
  { href: '#languages', label: 'Мови' },
  { href: '#projects', label: 'Проєкти' },
  { href: '#reviews', label: 'Відгуки' },
];

// children — сюди App передає кнопку перемикання теми (вона потрапляє в навігацію)
function Header({ name, role, contacts, children }) {
  return (
    <header
      id="top"
      className="bg-linear-to-br from-amber-900 via-amber-800 to-orange-700 p-6 text-white sm:p-10 dark:from-cyan-900 dark:via-sky-900 dark:to-blue-800"
    >
      <h1 className="text-4xl font-extrabold tracking-tight sm:text-5xl">{name}</h1>
      <p className="mt-3 max-w-2xl text-lg text-amber-100 dark:text-cyan-100">{role}</p>

      <address className="mt-6 not-italic">
        <ul className="grid gap-x-8 gap-y-1 text-sm text-amber-50 sm:grid-cols-2 dark:text-cyan-50">
          <li>
            Email:{' '}
            <a className="font-medium underline-offset-4 hover:underline" href={`mailto:${contacts.email}`}>
              {contacts.email}
            </a>
          </li>
          <li>
            Телефон:{' '}
            <a className="font-medium underline-offset-4 hover:underline" href={`tel:${contacts.phoneHref}`}>
              {contacts.phone}
            </a>
          </li>
          <li>Місто: {contacts.city}</li>
          <li>Водійські права: {contacts.license}</li>
        </ul>
      </address>

      <nav className="mt-6">
        <h2 className="sr-only">Навігація</h2>
        <ul className="flex flex-wrap gap-2">
          {NAV.map((item) => (
            <li key={item.href}>
              <a
                className="block rounded-full bg-white/15 px-4 py-1.5 text-sm font-medium transition hover:-translate-y-0.5 hover:bg-white hover:text-amber-900 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-white dark:hover:text-cyan-900"
                href={item.href}
              >
                {item.label}
              </a>
            </li>
          ))}
          <li>{children}</li>
        </ul>
      </nav>
    </header>
  );
}

export default Header;
