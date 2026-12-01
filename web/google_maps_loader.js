// The Flutter Maps plugin expects the Maps JavaScript SDK to be fully ready.
// Share one request across every map; a failed request can be retried.
(() => {
  let pending;
  let authFailed = false;
  let rejectLoad;
  const listeners = new Set();
  window.guiaAddMapsErrorListener = (listener) => listeners.add(listener);
  window.guiaRemoveMapsErrorListener = (listener) => listeners.delete(listener);
  const previousAuthFailure = window.gm_authFailure;
  window.gm_authFailure = () => {
    authFailed = true;
    rejectLoad?.();
    for (const listener of listeners) listener();
    if (typeof previousAuthFailure === 'function') previousAuthFailure();
  };
  window.guiaLoadGoogleMaps = (apiKey) => {
    if (authFailed) return Promise.reject(new Error('Google Maps authorization failed. Check the key and allowed referrers.'));
    if (window.google?.maps?.MapTypeId) return Promise.resolve();
    if (pending) return pending;
    if (!apiKey) {
      return Promise.reject(new Error(
        'Configure --dart-define=GOOGLE_MAPS_WEB_API_KEY for web maps.'
      ));
    }
    pending = new Promise((resolve, reject) => {
      const script = document.createElement('script');
      let timeout;
      const fail = () => {
        clearTimeout(timeout);
        script.remove();
        delete window.guiaGoogleMapsReady;
        pending = undefined;
        rejectLoad = undefined;
        reject(new Error('Google Maps JavaScript SDK could not be loaded.'));
      };
      rejectLoad = fail;
      window.guiaGoogleMapsReady = () => {
        if (!window.google?.maps?.MapTypeId) return fail();
        clearTimeout(timeout);
        rejectLoad = undefined;
        delete window.guiaGoogleMapsReady;
        resolve();
      };
      const params = new URLSearchParams({
        key: apiKey,
        loading: 'async',
        callback: 'guiaGoogleMapsReady',
        language: 'es',
        v: 'weekly',
      });
      script.src = `https://maps.googleapis.com/maps/api/js?${params}`;
      script.async = true;
      script.onerror = fail;
      timeout = setTimeout(fail, 7000);
      document.head.appendChild(script);
    });
    return pending;
  };
})();
