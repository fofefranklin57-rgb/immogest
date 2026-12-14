-- ═══════════════════════════════════════════════════════════════
-- V025 — Registre des paiements d'abonnement (anti-rejeu Fapshi)
-- ═══════════════════════════════════════════════════════════════
-- Utilisée par le Worker (/activate-plan) : avant d'activer un plan,
-- il insère la transaction Fapshi ici. La clé primaire sur trans_id
-- fait échouer un 2e INSERT (HTTP 409) : un même paiement ne peut
-- activer un plan qu'une seule fois. Si la mise à jour du plan échoue
-- ensuite, le Worker supprime la ligne pour permettre un nouvel essai.
--
-- Table interne : PAS dans ALLOWED_TABLES du Worker (/db), RLS actif
-- sans policy et aucun droit pour anon/authenticated — seule la clé
-- service_role du Worker y accède (même régime que V020).
--
-- ⚠️ À appliquer AVANT de déployer le Worker qui l'utilise, sinon
-- plus aucun abonnement payé ne peut être activé.
-- ═══════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS plan_transactions (
  trans_id   TEXT PRIMARY KEY,                       -- transId Fapshi
  tenant_id  UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  plan       TEXT NOT NULL CHECK (plan IN ('starter','pro','cabinet')),
  duree      INTEGER NOT NULL CHECK (duree IN (1,3,6,12)), -- en mois
  montant    NUMERIC NOT NULL CHECK (montant >= 0),  -- FCFA réellement payés
  ref        TEXT,                                   -- externalId Fapshi
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_plan_transactions_tenant
  ON plan_transactions (tenant_id, created_at DESC);

ALTER TABLE plan_transactions ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON plan_transactions FROM anon;
REVOKE ALL ON plan_transactions FROM authenticated;

INSERT INTO schema_migrations (version, description) VALUES
  ('V025', 'plan_transactions — registre anti-rejeu des paiements Fapshi')
ON CONFLICT (version) DO NOTHING;
