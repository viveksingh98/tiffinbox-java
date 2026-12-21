-- Course 10, unit 34: the kitchen's own login. One row: Kiran holds KITCHEN - no customer row (customer_id NULL, as Asha's) and no password
-- committed: password_hash starts NULL and TiffinBox stores a {bcrypt} hash at start from the config tree (secrets/tiffinbox/users/kiran), as
-- V8's rows. /kitchen asks for KITCHEN; the owner reaches it through TiffinBoxSecurity's RoleHierarchy bean (OWNER > KITCHEN). H2 and PostgreSQL.
INSERT INTO app_user (username, authority) VALUES ('Kiran', 'KITCHEN');
