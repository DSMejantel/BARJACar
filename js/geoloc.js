// Bouton « Me localiser » (GPS) sur la carte des aires (onglet Aires, tab=5), qui utilise le
// composant carte intégré de SQLPage. On essaie d'abord d'ajouter le bouton DANS la barre de
// zoom (+/-) ; si cette structure n'est pas trouvée, on place un bouton flottant sur la carte.
// Au clic : géolocalisation puis rechargement de la carte recentrée (c_lat/c_lon côté serveur).
(function () {
  if (!/[?&]tab=5(?:&|$)/.test(window.location.search)) return;

  var ICON = '<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24"'
    + ' fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">'
    + '<circle cx="12" cy="12" r="3"/><circle cx="12" cy="12" r="8"/>'
    + '<line x1="12" y1="2" x2="12" y2="4"/><line x1="12" y1="20" x2="12" y2="22"/>'
    + '<line x1="20" y1="12" x2="22" y2="12"/><line x1="2" y1="12" x2="4" y2="12"/></svg>';

  function locate(el) {
    if (!('geolocation' in navigator)) {
      alert("La géolocalisation n'est pas disponible sur cet appareil.");
      return;
    }
    el.style.opacity = '0.5';
    el.style.pointerEvents = 'none';
    navigator.geolocation.getCurrentPosition(
      function (pos) {
        window.location = '/index.sql?tab=5&c_lat=' + pos.coords.latitude.toFixed(6) + '&c_lon=' + pos.coords.longitude.toFixed(6);
      },
      function () {
        el.style.opacity = '';
        el.style.pointerEvents = '';
        alert("Impossible de vous localiser (autorisation refusée ou position indisponible).");
      },
      { enableHighAccuracy: true, timeout: 10000, maximumAge: 60000 }
    );
  }

  var done = false;

  // 1) Idéal : ajouter le bouton dans la barre de zoom Leaflet
  function injectInZoom() {
    var bar = document.querySelector('.leaflet-control-zoom');
    if (!bar) return false;
    if (!bar.querySelector('.leaflet-control-zoom-locate')) {
      var a = document.createElement('a');
      a.href = '#';
      a.className = 'leaflet-control-zoom-locate';
      a.title = 'Me localiser';
      a.setAttribute('role', 'button');
      a.style.cssText = 'display:flex;align-items:center;justify-content:center';
      a.innerHTML = ICON;
      a.addEventListener('click', function (e) { e.preventDefault(); e.stopPropagation(); locate(a); });
      bar.appendChild(a);
    }
    return true;
  }

  // 2) Repli : bouton flottant posé sur le conteneur de la carte
  function injectFloating() {
    var cont = document.querySelector('.leaflet-container') || document.getElementById('map');
    if (!cont) return false;
    if (document.querySelector('.geoloc-float')) return true;
    if (getComputedStyle(cont).position === 'static') cont.style.position = 'relative';
    var b = document.createElement('a');
    b.href = '#';
    b.className = 'geoloc-float';
    b.title = 'Me localiser';
    b.setAttribute('role', 'button');
    b.innerHTML = ICON;
    b.style.cssText = 'position:absolute;top:80px;left:10px;z-index:1000;width:30px;height:30px;'
      + 'background:#fff;color:#333;display:flex;align-items:center;justify-content:center;'
      + 'border:2px solid rgba(0,0,0,.2);border-radius:4px;box-shadow:0 1px 5px rgba(0,0,0,.4);cursor:pointer';
    b.addEventListener('click', function (e) { e.preventDefault(); e.stopPropagation(); locate(b); });
    cont.appendChild(b);
    return true;
  }

  function start() {
    if (injectInZoom()) { done = true; return; }
    // La carte peut se construire après coup : on observe le DOM et on sonde.
    var obs = new MutationObserver(function () { if (!done && injectInZoom()) { done = true; obs.disconnect(); clearInterval(iv); } });
    obs.observe(document.body, { childList: true, subtree: true });
    var tries = 0;
    var iv = setInterval(function () {
      tries++;
      if (!done && injectInZoom()) { done = true; obs.disconnect(); clearInterval(iv); return; }
      // Après ~5 s sans barre de zoom, on pose le bouton flottant si la carte est là.
      if (!done && tries > 16 && injectFloating()) { done = true; obs.disconnect(); clearInterval(iv); return; }
      if (tries > 60) { obs.disconnect(); clearInterval(iv); }
    }, 300);
  }

  if (document.readyState !== 'loading') start();
  else document.addEventListener('DOMContentLoaded', start);
})();
