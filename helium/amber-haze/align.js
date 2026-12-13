// Match Omarchy's centered "cover" crop in the browser's CSS pixels.
(() => {
  const wallpaper = new Image();
  function align() {
    const root = document.documentElement;
    if (!root || !wallpaper.naturalWidth || !innerWidth || !innerHeight) return;

    // The two external screens use 1x and the laptop uses 2x. Account for
    // page zoom separately from display scale, even with vertical tabs.
    const contentHeight = Math.max(1, outerHeight - 39); // Helium toolbar and frame
    const scale = devicePixelRatio * innerHeight / contentHeight >= 1.5 ? 2 : 1;
    const zoom = devicePixelRatio / scale;
    const width = Math.max(innerWidth, screen.width / zoom);
    const height = Math.max(innerHeight, screen.height / zoom);
    const cover = Math.max(width / wallpaper.naturalWidth, height / wallpaper.naturalHeight);
    const w = wallpaper.naturalWidth * cover;
    const h = wallpaper.naturalHeight * cover;

    // Wayland hides window coordinates. Anchor a full tile at its bottom
    // right (6px gap, 2px border, 5px Helium frame). Center split axes.
    function origin(screenSize, outer, inner) {
      const spare = screenSize - outer;
      const inset = spare <= 2 ? 0 : 5;
      const margin = spare <= 2 ? 0 : spare <= 80 ? 8 : spare / 2;
      return Math.max(0, (screenSize - margin - inset) / zoom - inner);
    }
    const x = (width - w) / 2 - origin(screen.width, outerWidth, innerWidth);
    const y = (height - h) / 2 - origin(screen.height, outerHeight, innerHeight);
    root.style.setProperty('--amber-size', w + 'px ' + h + 'px');
    root.style.setProperty('--amber-position', x + 'px ' + y + 'px');
  }

  let frame;
  function schedule() {
    cancelAnimationFrame(frame);
    frame = requestAnimationFrame(align);
  }
  wallpaper.onload = schedule;
  wallpaper.src = chrome.runtime.getURL('haze.jpg');
  addEventListener('resize', schedule);
  addEventListener('pageshow', schedule);
  addEventListener('focus', schedule);
  document.addEventListener('visibilitychange', schedule);
  document.addEventListener('fullscreenchange', schedule);
  function trackScale() {
    matchMedia('(resolution: ' + devicePixelRatio + 'dppx)').addEventListener('change', () => {
      schedule();
      trackScale();
    }, { once: true });
  }
  trackScale();
})();
