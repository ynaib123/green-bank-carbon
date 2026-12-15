CREATE TABLE IF NOT EXISTS app_users (
    id BIGSERIAL PRIMARY KEY,
    email VARCHAR(254) NOT NULL UNIQUE,
    password_hash VARCHAR(100) NOT NULL,
    role VARCHAR(20) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS transactions (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL,
    merchant_category VARCHAR(60) NOT NULL,
    country_code VARCHAR(2) NOT NULL,
    channel VARCHAR(20) NOT NULL,
    amount NUMERIC(14, 2) NOT NULL,
    carbon_kg_co2e NUMERIC(14, 4),
    currency VARCHAR(3) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT chk_transaction_amount_positive CHECK (amount > 0)
);

ALTER TABLE transactions
    ADD COLUMN IF NOT EXISTS carbon_kg_co2e NUMERIC(14, 4);

CREATE TABLE IF NOT EXISTS activity_categories (
    code VARCHAR(60) PRIMARY KEY,
    display_name VARCHAR(100) NOT NULL,
    active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS carbon_factors (
    id BIGSERIAL PRIMARY KEY,
    category_code VARCHAR(60) NOT NULL REFERENCES activity_categories(code),
    region VARCHAR(2) NOT NULL,
    kg_co2e_per_mad NUMERIC(12, 6) NOT NULL,
    effective_from DATE NOT NULL,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT chk_carbon_factor_positive CHECK (kg_co2e_per_mad > 0)
);

CREATE TABLE IF NOT EXISTS challenges (
    id BIGSERIAL PRIMARY KEY,
    title VARCHAR(100) NOT NULL,
    description VARCHAR(1000),
    target_kg_co2e NUMERIC(12, 3) NOT NULL,
    starts_on DATE NOT NULL,
    ends_on DATE NOT NULL,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT chk_challenge_dates CHECK (ends_on >= starts_on),
    CONSTRAINT chk_challenge_target_positive CHECK (target_kg_co2e > 0)
);

CREATE TABLE IF NOT EXISTS challenge_participations (
    id BIGSERIAL PRIMARY KEY,
    challenge_id BIGINT NOT NULL REFERENCES challenges(id),
    user_id BIGINT NOT NULL,
    joined_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT uq_challenge_user UNIQUE (challenge_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_transactions_user_created
    ON transactions(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_transactions_category
    ON transactions(merchant_category);
CREATE INDEX IF NOT EXISTS idx_factor_lookup
    ON carbon_factors(category_code, region, effective_from DESC);
