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

  // APK update signup. Paste a dedicated form endpoint (e.g. your own
  // Formspree form) to enable it; left empty so no personal ID is exposed.
  const FORM_ENDPOINT = 'https://formspree.io/f/xvkrbanv';
  const subscribe = document.getElementById('subscribe');
  if (subscribe) {
    const input = document.getElementById('subscribe-email');
    const note = document.getElementById('subscribe-note');
    subscribe.addEventListener('submit', async (e) => {
      e.preventDefault();
      const email = input.value.trim();
      if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email)) {
        note.textContent = 'Please enter a valid email address.';
        note.dataset.tone = 'error';
        input.focus();
        return;
      }
      if (!FORM_ENDPOINT) {
        note.textContent = 'Update signup is not connected yet.';
        note.dataset.tone = '';
        return;
      }
      note.textContent = 'Sending…';
      note.dataset.tone = '';
      try {
        const res = await fetch(FORM_ENDPOINT, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            Accept: 'application/json',
          },
          body: JSON.stringify({
            email,
            _subject: 'BunkSafe APK updates',
            source: 'BunkSafe product page',
          }),
        });
        if (!res.ok) throw new Error('bad status');
        note.textContent = 'You are on the list - thanks!';
        note.dataset.tone = 'ok';
        subscribe.reset();
      } catch (_) {
        note.textContent = 'Could not send right now. Please try again later.';
        note.dataset.tone = 'error';
      }
    });
  }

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
