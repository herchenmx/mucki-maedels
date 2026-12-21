'use strict';

// Browser features the Dart code cannot reach directly: saving and picking the
// backup file, asking the browser to keep our storage, and reminder notifications.
// Everything here is best-effort and never throws into the app.
window.muckiBackup = {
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

  // Opens a mailto: link (the phone's mail app) or a web page.
  open(url) {
    if (url.startsWith('mailto:')) window.location.href = url;
    else window.open(url, '_blank', 'noopener');
  },

  async copy(text) {
    try {
      await navigator.clipboard.writeText(text);
      return true;
    } catch (e) {
      return false;
    }
  },

  device() {
    return navigator.userAgent || 'unknown';
  },
};
