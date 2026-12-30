'use strict';

// Browser features the Dart code cannot reach directly: saving and picking the
// backup file, asking the browser to keep our storage, and reminder notifications.
// Everything here is best-effort and never throws into the app.
window.muckiBackup = {
  // Keeps the screen on (while a rest timer runs). Where the browser cannot, nothing happens.
  keepAwake(on) {
    wantAwake = on;
    if (on) requestWakeLock();
    else releaseWakeLock();
  },

  // Saves [text] as a file. Resolves to:
  //  'saved'       the browser finished writing (save dialog / share sheet completed)
  //  'cancelled'   the user closed the dialog
  //  'unconfirmed' a normal download was started; the browser does not tell us if it was kept
  async save(filename, text) {
    const type = 'application/json';
    // 1. Desktop Chrome / Edge: a real save dialog, and we know when the file is written.
    if (typeof window.showSaveFilePicker === 'function') {
      try {
        const handle = await window.showSaveFilePicker({
          suggestedName: filename,
          types: [{ description: 'Mucki Mädels backup', accept: { [type]: ['.json'] } }],
        });
        const writable = await handle.createWritable();
        await writable.write(text);
        await writable.close();
        return 'saved';
      } catch (e) {
        if (e && e.name === 'AbortError') return 'cancelled';
        // anything else: fall through to the next way
      }
    }
    // 2. Phones: the share sheet (Files, Drive, iCloud...). It resolves when the user finished it.
    try {
      const file = new File([text], filename, { type });
      if (navigator.canShare && navigator.canShare({ files: [file] })) {
        await navigator.share({ files: [file], title: 'Mucki Mädels backup' });
        return 'saved';
      }
    } catch (e) {
      if (e && e.name === 'AbortError') return 'cancelled';
    }
    // 3. Plain download. We cannot see whether the user kept it.
    const url = URL.createObjectURL(new Blob([text], { type }));
    const a = document.createElement('a');
    a.href = url;
    a.download = filename;
    document.body.appendChild(a);
    a.click();
    a.remove();
    setTimeout(() => URL.revokeObjectURL(url), 60000);
    return 'unconfirmed';
  },

  // Lets the user pick a backup file. Resolves to its text, or null if they cancelled.
  pick() {
    return new Promise((resolve) => {
      const input = document.createElement('input');
      input.type = 'file';
      input.accept = '.json,application/json';
      input.style.display = 'none';
      input.addEventListener('change', async () => {
        const file = input.files && input.files[0];
        input.remove();
        if (!file) return resolve(null);
        try {
          resolve(await file.text());
        } catch (e) {
          resolve(null);
        }
      });
      input.addEventListener('cancel', () => {
        input.remove();
        resolve(null);
      });
      document.body.appendChild(input);
      input.click();
    });
  },

  // true = the browser promised not to delete our data on its own, false = no promise,
  // null = this browser cannot say.
  async persist() {
    try {
      if (!navigator.storage || !navigator.storage.persist) return null;
      if (await navigator.storage.persisted()) return true;
      return await navigator.storage.persist();
    } catch (e) {
      return null;
    }
  },

  notifPermission() {
    return 'Notification' in window ? Notification.permission : 'unsupported';
  },

  async requestNotif() {
    try {
      if (!('Notification' in window)) return 'unsupported';
      return await Notification.requestPermission();
    } catch (e) {
      return 'denied';
    }
  },

  async notify(title, body) {
    try {
      if (!('Notification' in window) || Notification.permission !== 'granted') return false;
      const reg = navigator.serviceWorker && (await navigator.serviceWorker.getRegistration());
      const options = { body, tag: 'backup-reminder', icon: 'icons/Icon-192.png' };
      if (reg) await reg.showNotification(title, options);
      else new Notification(title, options);
      return true;
    } catch (e) {
      return false;
    }
  },

  // Gives the service worker what it needs to remind us while the app is closed
  // (only some browsers allow that, see periodicSync), and registers / removes it.
  async syncState(enabled, lastExportMs, baselineMs, lastNotifiedMs) {
    try {
      const cache = await caches.open('backup-state');
      const url = new URL('backup-state.json', document.baseURI).href;
      await cache.put(
        url,
        new Response(JSON.stringify({ enabled, lastExport: lastExportMs, baseline: baselineMs, lastNotified: lastNotifiedMs })),
      );
      const reg = navigator.serviceWorker && (await navigator.serviceWorker.getRegistration());
      if (reg && reg.periodicSync) {
        if (enabled) await reg.periodicSync.register('backup-reminder', { minInterval: 24 * 60 * 60 * 1000 });
        else await reg.periodicSync.unregister('backup-reminder');
      }
    } catch (e) {
      // not supported here: reminders still show when the app is opened
    }
  },

  // Calls [callback] every time the app comes back to the foreground.
  onVisible(callback) {
    document.addEventListener('visibilitychange', () => {
      if (!document.hidden) callback();
    });
  },

  // Calls [callback] when a new version has been downloaded and is waiting.
  async onUpdateReady(callback) {
    try {
      if (!('serviceWorker' in navigator)) return;
      const reg = await navigator.serviceWorker.ready;
      // Without an active worker this is the first install, not an update.
      const check = () => {
        if (reg.active && reg.waiting) callback();
      };
      const watch = (worker) => worker && worker.addEventListener('statechange', check);
      reg.addEventListener('updatefound', () => watch(reg.installing));
      watch(reg.installing);
      check();
      // An installed app can stay open for days: look again when it comes back.
      document.addEventListener('visibilitychange', () => {
        if (!document.hidden) reg.update().catch(() => {});
      });
    } catch (e) {
      // no service worker here: nothing to update
    }
  },

  // Switches to the waiting version and reloads the page.
  async applyUpdate() {
    const reg = await navigator.serviceWorker.getRegistration();
    if (!reg || !reg.waiting) return window.location.reload(); // another tab already switched
    navigator.serviceWorker.addEventListener('controllerchange', () => window.location.reload(), { once: true });
    reg.waiting.postMessage('skipWaiting');
  },

  // Opens a mailto: link: the phone or computer picks the mail app.
  open(url) {
    if (url.startsWith('mailto:')) window.location.href = url;
  },

  device() {
    return navigator.userAgent || 'unknown';
  },

  // True when the app was started from the home screen (installed), false in a normal browser tab.
  isInstalled() {
    try {
      const modes = ['standalone', 'fullscreen', 'minimal-ui', 'window-controls-overlay'];
      return window.navigator.standalone === true || modes.some((m) => window.matchMedia('(display-mode: ' + m + ')').matches);
    } catch (e) {
      return false;
    }
  },

  // 'ios', 'android' or 'other'.
  platformKind() {
    const ua = navigator.userAgent || '';
    if (/iPhone|iPad|iPod/.test(ua) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1)) return 'ios';
    if (/Android/.test(ua)) return 'android';
    return 'other';
  },

  // Chrome (Android, desktop) lets a page open its own install prompt. Safari does not.
  canPromptInstall() {
    return !!window.__installPrompt;
  },

  // Resolves to true if the user accepted the browser's install prompt.
  async promptInstall() {
    const e = window.__installPrompt;
    if (!e) return false;
    try {
      e.prompt();
      const choice = await e.userChoice;
      window.__installPrompt = null;
      return choice && choice.outcome === 'accepted';
    } catch (err) {
      return false;
    }
  },
};

// The browser drops a wake lock when the app goes to the background, so ask again on return.
let wantAwake = false;
let wakeLock = null;

async function requestWakeLock() {
  if (wakeLock || !navigator.wakeLock || document.visibilityState !== 'visible') return;
  try {
    const lock = await navigator.wakeLock.request('screen');
    if (!wantAwake || wakeLock) return void lock.release();
    wakeLock = lock;
    lock.addEventListener('release', () => {
      if (wakeLock === lock) wakeLock = null;
    });
  } catch (e) {
    // Battery saver or not allowed: the timer works without it.
  }
}

function releaseWakeLock() {
  const lock = wakeLock;
  wakeLock = null;
  if (lock) lock.release().catch(() => {});
}

document.addEventListener('visibilitychange', () => {
  if (wantAwake) requestWakeLock();
});

// Chrome fires this early; keep the event so the install button can use it later.
window.addEventListener('beforeinstallprompt', (e) => {
  e.preventDefault();
  window.__installPrompt = e;
});
