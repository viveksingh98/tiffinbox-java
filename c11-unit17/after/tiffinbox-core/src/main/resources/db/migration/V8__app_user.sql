-- Course 10, unit 08: TiffinBox's users table in Course 7's migration folder. No password is committed: password_hash
-- starts NULL and TiffinBox stores a {bcrypt} hash at start from the config tree (secrets/tiffinbox/users/<lower-case name>) for a row
-- that has none. One status column (enabled); Asha is the owner with no customer row; Ravi is the seeded customer Ravi. H2 and PostgreSQL.
CREATE TABLE app_user (
    username      VARCHAR(60)  NOT NULL PRIMARY KEY,
    password_hash VARCHAR(100),
    enabled       BOOLEAN      NOT NULL DEFAULT TRUE,
    authority     VARCHAR(20)  NOT NULL,
    customer_id   BIGINT REFERENCES customer (id)
);
INSERT INTO app_user (username, authority) VALUES ('Asha', 'OWNER');
-- BLUE C10-S2 (RED #91): every seeded customer becomes a principal; a row with no hash signs in only once its config-tree file exists.
INSERT INTO app_user (username, authority, customer_id) SELECT name, 'CUSTOMER', id FROM customer WHERE name IN ('Ravi', 'Meera', 'Sunil', 'Priya');
