function Profile({ paragraphs }) {
  return (
    <section id="profile" className="scroll-mt-6">
      <h2 className="mb-4 border-b-2 border-amber-200 pb-2 text-2xl font-bold text-slate-900 dark:border-cyan-900/60 dark:text-slate-50">Профіль</h2>
      <div className="space-y-3 rounded-xl border-l-4 border-amber-600 bg-amber-50 p-5 leading-relaxed dark:border-cyan-500 dark:bg-slate-800/60">
        {paragraphs.map((text, i) => (
          <p key={i}>{text}</p>
        ))}
      </div>
    </section>
  );
}

export default Profile;
