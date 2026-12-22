package com.tiffinbox.web;

import org.springframework.jdbc.core.JdbcTemplate;

/** PLANT (unit 21, a scratch copy only): a write that uses neither repository, by JdbcTemplate. No bean, nothing calls it. */
class JdbcAdd {
    private final JdbcTemplate jdbc;
    JdbcAdd(JdbcTemplate jdbc) { this.jdbc = jdbc; }
    void add(String name) {
        jdbc.update("INSERT INTO customer (name, meals_per_day, price_per_meal, meal_type) VALUES (?, 1, 100, 'VEG')", name);
    }
}
