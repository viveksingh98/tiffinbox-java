-- Course 10, unit 06: who added a customer and who changed it last - the signed-in principal's name, filled by Spring Data's auditing
-- (TiffinBoxAuditor reads it from the SecurityContextHolder). VARCHAR(60), the length of a user's name like the customer's own; the
-- four seeded rows and every row written before this migration keep NULL - nothing back-fills them. The same file runs on H2 and PostgreSQL.
ALTER TABLE customer ADD COLUMN created_by VARCHAR(60);
ALTER TABLE customer ADD COLUMN updated_by VARCHAR(60);
