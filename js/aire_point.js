// Saisie d'une aire de covoiturage en cliquant sur la carte.
// S'inspire de pick_point.js : clic -> marqueur déplaçable -> remplit les champs.
// Spécifique BARJACar : les champs du formulaire s'appellent "Lat" et "Lon",
// et la configuration (centre, zoom, URL des points, id édité) est lue sur #map.
(function () {
  function init() {
    var el = document.getElementById('map');
    if (!el || typeof L === 'undefined') return;

    var lat = document.querySelector('input[name=Lat]');
    var lng = document.querySelector('input[name=Lon]');
    if (!lat || !lng) return;

    var cLat = parseFloat(el.dataset.lat);
    var cLon = parseFloat(el.dataset.lon);
    var cZoom = parseInt(el.dataset.zoom, 10);
    if (isNaN(cLat)) cLat = 44.52;
    if (isNaN(cLon)) cLon = 3.50;
    if (isNaN(cZoom)) cZoom = 9;
    var pointsUrl = el.dataset.points || '/aires/points_json.sql';
    var editId = el.dataset.id || '';

    var map = L.map('map').setView([cLat, cLon], cZoom);
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
      attribution: '&copy; OpenStreetMap',
      maxZoom: 19
    }).addTo(map);

    // Aires existantes en gris, pour le contexte (exclut celle en cours d'édition)
    var others = [];
    fetch(pointsUrl + '?id=' + encodeURIComponent(editId))
      .then(function (r) { return r.json(); })
      .then(function (pts) {
        (pts || []).forEach(function (p) {
          if (p.lat == null || p.lng == null) return;
          L.circleMarker([p.lat, p.lng], {
            radius: 6, color: '#666', fillColor: '#999', fillOpacity: 0.6, weight: 1
          }).bindTooltip(p.nom || '').addTo(map);
          others.push([p.lat, p.lng]);
        });
        // Si aucune coordonnée saisie, on cadre sur les aires existantes
        if (isNaN(parseFloat(lat.value)) && others.length) {
          map.fitBounds(others, { padding: [30, 30], maxZoom: 13 });
        }
      })
      .catch(function (e) { console.warn('Aires existantes indisponibles', e); });

    var marker = null;
    function setPosition(latlng) {
      if (!marker) {
        marker = L.marker(latlng, { draggable: true }).addTo(map);
        marker.on('dragend', function () { setPosition(marker.getLatLng()); });
      } else {
        marker.setLatLng(latlng);
      }
      lat.value = latlng.lat.toFixed(6);
      lng.value = latlng.lng.toFixed(6);
    }

    // Position initiale : coordonnées déjà renseignées (édition), sinon rien jusqu'au clic
    var a0 = parseFloat(lat.value), b0 = parseFloat(lng.value);
    if (!isNaN(a0) && !isNaN(b0)) {
      setPosition(L.latLng(a0, b0));
      map.setView([a0, b0], Math.max(cZoom, 14));
    }

    // Clic sur la carte -> place / déplace le marqueur
    map.on('click', function (e) { setPosition(e.latlng); });

    // Saisie manuelle -> le marqueur suit
    [lat, lng].forEach(function (input) {
      input.addEventListener('change', function () {
        var a = parseFloat(lat.value), b = parseFloat(lng.value);
        if (!isNaN(a) && !isNaN(b)) { setPosition(L.latLng(a, b)); map.panTo([a, b]); }
      });
    });
  }

  // Leaflet peut être : déjà global (intégré au bundle SQLPage), chargé de façon
  // asynchrone, ou absent de cette page. On couvre les trois cas.
  function whenLeafletReady(cb) {
    if (window.L) { cb(); return; }
    var tries = 0;
    var iv = setInterval(function () {
      if (window.L) { clearInterval(iv); cb(); return; }
      if (++tries > 20) {               // ~2 s d'attente
        clearInterval(iv);
        // Dernier recours : tenter de charger Leaflet depuis l'asset SQLPage.
        // Si l'URL ne convient pas à votre version, remplacez-la par celle visible
        // dans le code source d'une page carte qui fonctionne (ex. trajet_carte.sql).
        if (!document.querySelector('link[data-leaflet-fallback]')) {
          var l = document.createElement('link');
          l.rel = 'stylesheet'; l.href = '/static/leaflet/leaflet.css';
          l.setAttribute('data-leaflet-fallback', '1');
          document.head.appendChild(l);
        }
        var s = document.createElement('script');
        s.src = '/static/leaflet/leaflet.js';
        s.onload = function () { if (window.L) cb(); else console.error('Leaflet chargé mais L indéfini'); };
        s.onerror = function () { console.error('Leaflet introuvable à /static/leaflet/leaflet.js'); };
        document.head.appendChild(s);
      }
    }, 100);
  }

  function start() { whenLeafletReady(init); }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', start);
  } else {
    start();
  }
})();
