// Keep the browser cache in RAM instead of on the hard disk.
pref("browser.cache.disk.enable", false);
pref("browser.cache.memory.enable", true);
pref("browser.cache.memory.capacity", 524288);
pref("browser.sessionstore.interval", 60000);
// Native KDE file dialogs
pref("widget.use-xdg-desktop-portal.file-picker", 1);
