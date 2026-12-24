-- Codes de validation (inscription et mot de passe oublié) : conservés côté serveur
CREATE TABLE codes_verification (
    id TEXT PRIMARY KEY,
    usage TEXT NOT NULL,
    username TEXT NOT NULL,
    nom TEXT,
    prenom TEXT,
    tel TEXT,
    courriel TEXT NOT NULL,
    code TEXT NOT NULL,
    essais INTEGER NOT NULL DEFAULT 0,
    valide INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Échecs de connexion et d'activation (limite les essais de mots de passe)
CREATE TABLE tentatives (
    cle TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX idx_tentatives ON tentatives(cle, created_at);
CREATE INDEX idx_codes_courriel ON codes_verification(courriel, created_at);

-- Index utiles quand le nombre de trajets augmente
CREATE INDEX idx_session_username ON login_session(username);
CREATE INDEX idx_trajets_jour ON trajets(jour);
CREATE INDEX idx_trajets_user ON trajets(user_id);
CREATE INDEX idx_resa_trajet ON resa(trajet_id);
CREATE INDEX idx_arrets_trajet ON arrets(trajet_id);

-- Le code d'activation connu 'admin123' est remplacé par un code aléatoire.
-- Pour le lire à l'installation :
--   sqlite3 sqlpage/sqlpage.db "SELECT activation FROM user_info WHERE username='admin_commune'"
UPDATE user_info SET activation = lower(hex(randomblob(16))) WHERE activation = 'admin123';

-- Coordonnées inversées de l'aire "Place de Méjantel"
UPDATE aires SET covoit_Lon = covoit_Lat, covoit_Lat = covoit_Lon
WHERE covoit = 'Place de Méjantel' AND covoit_Lon > 40;
