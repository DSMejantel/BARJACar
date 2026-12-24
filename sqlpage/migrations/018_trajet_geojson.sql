-- Tracé routier du trajet (géométrie GeoJSON renvoyée par l'API itinéraire de l'IGN),
-- mémorisé une seule fois à la création pour l'afficher sur la carte sans nouvel appel.
ALTER TABLE trajets ADD COLUMN geojson TEXT;
