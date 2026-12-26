// Saisie assistée d'adresses via la Base Adresse Nationale (service public : api-adresse.data.gouv.fr).
// Amélioration progressive : sans JavaScript, le géocodage se fait côté serveur.
(function () {
  var API = 'https://api-adresse.data.gouv.fr/search/';
  // Champ texte -> champs cachés qui reçoivent les coordonnées de l'adresse choisie
  var MAP = {
    user_search_D: { lon: 'dep_Lon', lat: 'dep_Lat' },
    user_search_A: { lon: 'arr_Lon', lat: 'arr_Lat' },
    user_search_C: { lon: 'c_lon', lat: 'c_lat', submit: true },   // carte : recherche de destinations dans un rayon (soumission auto à la sélection)
    besoin:        { lon: 'besoin_Lon', lat: 'besoin_Lat' },
    depart:        {},   // préférences : aide à la frappe, pas de coordonnées à stocker
    arrivee:       {}
  };

  function attach(input, conf) {
    var form = input.form;
    if (!form) return;
    var lonEl = conf.lon ? form.querySelector('[name="' + conf.lon + '"]') : null;
    var latEl = conf.lat ? form.querySelector('[name="' + conf.lat + '"]') : null;
    var anchor = input.closest('.input-group') || input;
    input.setAttribute('autocomplete', 'off');

    // La liste est insérée juste sous le champ, dans un conteneur positionné :
    // elle suit le champ quelle que soit la mise en page ou le défilement.
    var holder = document.createElement('div');
    holder.className = 'adr-field';
    anchor.parentNode.insertBefore(holder, anchor);
    holder.appendChild(anchor);

    var box = document.createElement('div');
    box.className = 'adr-suggest';
    box.setAttribute('role', 'listbox');
    holder.appendChild(box);

    var timer, items = [], active = -1, lastQuery = null;

    function clearCoords() { if (lonEl) lonEl.value = ''; if (latEl) latEl.value = ''; }
    function close() { box.style.display = 'none'; box.innerHTML = ''; active = -1; }

    function choose(f) {
      input.value = f.properties.label;
      if (lonEl) lonEl.value = f.geometry.coordinates[0];
      if (latEl) latEl.value = f.geometry.coordinates[1];
      close();
      // Soumission automatique : la recherche se lance dès qu'une adresse est choisie
      if (conf.submit && lonEl && latEl && lonEl.value && latEl.value) {
        if (typeof form.requestSubmit === 'function') form.requestSubmit();
        else form.submit();
      }
    }

    function render() {
      box.innerHTML = '';
      items.forEach(function (f, i) {
        var d = document.createElement('div');
        d.className = 'adr-item' + (i === active ? ' active' : '');
        d.setAttribute('role', 'option');
        d.textContent = f.properties.label;
        d.addEventListener('mousedown', function (e) { e.preventDefault(); choose(f); });
        box.appendChild(d);
      });
      box.style.display = items.length ? 'block' : 'none';
    }

    function search() {
      var q = input.value.trim();
      if (q.length < 3) { close(); return; }
      if (q === lastQuery) return;
      lastQuery = q;
      fetch(API + '?limit=5&autocomplete=1&q=' + encodeURIComponent(q), { headers: { Accept: 'application/json' } })
        .then(function (r) { return r.ok ? r.json() : { features: [] }; })
        .then(function (data) {
          if (input.value.trim() !== q) return; // réponse obsolète
          items = (data.features || []).slice(0, 5);
          active = -1;
          render();
        })
        .catch(function () { close(); });
    }

    input.addEventListener('input', function () {
      clearCoords();            // toute frappe invalide l'adresse précédemment choisie
      clearTimeout(timer);
      timer = setTimeout(search, 250);
    });
    input.addEventListener('keydown', function (e) {
      if (box.style.display === 'none') return;
      if (e.key === 'ArrowDown') { active = Math.min(active + 1, items.length - 1); render(); e.preventDefault(); }
      else if (e.key === 'ArrowUp') { active = Math.max(active - 1, 0); render(); e.preventDefault(); }
      else if (e.key === 'Enter' && active >= 0) { choose(items[active]); e.preventDefault(); }
      else if (e.key === 'Escape') { close(); }
    });
    input.addEventListener('blur', function () { setTimeout(close, 150); });
  }

  function init() {
    Object.keys(MAP).forEach(function (name) {
      document.querySelectorAll('input[name="' + name + '"]').forEach(function (input) {
        if (!input.dataset.adr) { input.dataset.adr = '1'; attach(input, MAP[name]); }
      });
    });
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init);
  else init();
})();
