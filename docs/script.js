(() => {
  // Mobile navigation
  const toggle = document.querySelector('.nav-toggle');
  const menu = document.getElementById('nav-menu');
  const setMenu = (open) => {
    if (!toggle || !menu) return;
    menu.classList.toggle('open', open);
    toggle.setAttribute('aria-expanded', String(open));
    const icon = toggle.querySelector('.mi');
    if (icon) icon.className = open ? 'mi mi-close' : 'mi mi-menu';
  };
  if (toggle) {
    toggle.addEventListener('click', () =>
      setMenu(!menu.classList.contains('open')),
    );
    menu.addEventListener('click', (e) => {
      if (e.target.closest('a')) setMenu(false);
    });
  }

  // Copy-to-clipboard for code blocks
  document.querySelectorAll('[data-copy]').forEach((btn) => {
    btn.addEventListener('click', async () => {
      const code = btn.closest('.code')?.querySelector('code')?.innerText ?? '';
      const icon = btn.querySelector('.mi');
      try {
        await navigator.clipboard.writeText(code);
        if (icon) icon.className = 'mi mi-check';
        btn.classList.add('copied');
        setTimeout(() => {
          if (icon) icon.className = 'mi mi-content_copy';
          btn.classList.remove('copied');
        }, 1400);
      } catch (_) {
        /* clipboard unavailable - ignore */
      }
    });
  });

  // Scroll reveal, disabled for reduced motion
  const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const items = document.querySelectorAll('.reveal');
  if (reduced || !('IntersectionObserver' in window)) {
    items.forEach((el) => el.classList.add('in'));
  } else {
    const io = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add('in');
            io.unobserve(entry.target);
          }
        });
      },
      { threshold: 0.12, rootMargin: '0px 0px -40px 0px' },
    );
    items.forEach((el) => io.observe(el));
  }
})();
