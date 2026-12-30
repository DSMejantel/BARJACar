-- Demande d'aire par un simple utilisateur : l'aire est créée en base mais en attente de
-- validation par la collectivité. On ajoute un drapeau de validation et le demandeur.
-- Les aires existantes sont considérées comme validées.
ALTER TABLE aires ADD COLUMN valide INTEGER DEFAULT 1;
ALTER TABLE aires ADD COLUMN demandeur TEXT;
