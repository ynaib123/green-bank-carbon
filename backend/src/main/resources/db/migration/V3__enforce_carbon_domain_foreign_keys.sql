ALTER TABLE transactions
    ADD CONSTRAINT fk_transactions_user
        FOREIGN KEY (user_id) REFERENCES app_users(id),
    ADD CONSTRAINT fk_transactions_category
        FOREIGN KEY (merchant_category) REFERENCES activity_categories(code);

ALTER TABLE challenge_participations
    ADD CONSTRAINT fk_challenge_participations_user
        FOREIGN KEY (user_id) REFERENCES app_users(id);

CREATE INDEX IF NOT EXISTS idx_challenge_participations_user
    ON challenge_participations(user_id);
