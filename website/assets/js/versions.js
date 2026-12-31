(() => {
  const tabs = Array.from(document.querySelectorAll('[role="tab"]'));
  const panels = Array.from(document.querySelectorAll('[data-panel]'));
  const titles = {
    monolith: 'BFlow architecture: Monolith',
    serverless: 'BFlow architecture: Serverless',
  };

  function resizeFrame(frame) {
    try {
      const childDocument = frame.contentDocument;
      const body = childDocument.body;
      const root = childDocument.documentElement;
      if (!body || !root) return;

      const updateHeight = () => {
        frame.style.height = `${Math.max(body.scrollHeight, root.scrollHeight)}px`;
      };

      updateHeight();
      if (typeof ResizeObserver !== 'undefined') {
        new ResizeObserver(updateHeight).observe(root);
      }
      new MutationObserver(updateHeight).observe(body, {
        attributes: true,
        childList: true,
        characterData: true,
        subtree: true,
      });
      frame.contentWindow.addEventListener('resize', updateHeight);
    } catch {
      // Keep the minimum height if the embedded page cannot be measured.
    }
  }

  function selectVersion(version, updateHash = true) {
    for (const tab of tabs) {
      const selected = tab.dataset.version === version;
      tab.setAttribute('aria-selected', String(selected));
      tab.tabIndex = selected ? 0 : -1;
    }

    for (const panel of panels) {
      panel.hidden = panel.dataset.panel !== version;
    }

    document.title = titles[version] || titles.monolith;
    const frame = document.getElementById(`frame-${version}`);
    if (frame) resizeFrame(frame);
    if (updateHash) history.replaceState(null, '', `#${version}`);
  }

  for (const tab of tabs) {
    tab.addEventListener('click', () => selectVersion(tab.dataset.version));
    tab.addEventListener('keydown', (event) => {
      const index = tabs.indexOf(tab);
      let nextIndex = index;
      if (event.key === 'ArrowRight') nextIndex = (index + 1) % tabs.length;
      if (event.key === 'ArrowLeft') nextIndex = (index - 1 + tabs.length) % tabs.length;
      if (event.key === 'Home') nextIndex = 0;
      if (event.key === 'End') nextIndex = tabs.length - 1;
      if (nextIndex !== index) {
        event.preventDefault();
        tabs[nextIndex].focus();
        selectVersion(tabs[nextIndex].dataset.version);
      }
    });
  }

  for (const frame of document.querySelectorAll('iframe')) {
    frame.addEventListener('load', () => resizeFrame(frame));
  }

  const initialVersion = window.location.hash.slice(1);
  selectVersion(initialVersion === 'serverless' ? 'serverless' : 'monolith', false);
})();
