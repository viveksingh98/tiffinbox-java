package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.junit.jupiter.api.BeforeEach;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.client.RestTestClient;

/** Course 10, unit 08: the users table answers sign-in — exact name, a stored hash, no hash no sign-in. */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT,
        properties = "tiffinbox.shutdown-token=not-the-real-token")
class UsersTableTest {

    @LocalServerPort int port;
    RestTestClient client;

    @BeforeEach
    void client() {
        client = RestTestClient.bindToServer().baseUrl("http://127.0.0.1:" + port).build();
    }
    @Autowired JdbcTemplate jdbc;

    @Test
    void ashaSignsInFromTheTable() {
        client.get().uri("/revenue").headers(h -> h.setBasicAuth("Asha", TestUsers.ASHA)).exchange().expectStatus().isOk();
        String hash = jdbc.queryForObject("select password_hash from app_user where username = 'Asha'", String.class);
        assertThat(hash).startsWith("{bcrypt}$2a$10$").hasSize(68).doesNotContain(TestUsers.ASHA);
    }

    @Test
    void theNameIsComparedAsStored() {
        client.get().uri("/revenue").headers(h -> h.setBasicAuth("asha", TestUsers.ASHA)).exchange().expectStatus().isUnauthorized();
    }

    @Test
    void aRowWithNoHashCannotSignIn() {
        jdbc.update("merge into app_user (username, authority) key (username) values ('Nobody', 'OWNER')");
        client.get().uri("/revenue").headers(h -> h.setBasicAuth("Nobody", "")).exchange().expectStatus().isUnauthorized();
        client.get().uri("/revenue").headers(h -> h.setBasicAuth("Nobody", TestUsers.ASHA)).exchange().expectStatus().isUnauthorized();
    }

    @Test
    void ravisRowNamesTheSeededCustomer() {
        Long id = jdbc.queryForObject("select u.customer_id from app_user u join customer c on c.id = u.customer_id where u.username = 'Ravi' and c.name = 'Ravi'", Long.class);
        assertThat(id).isNotNull();
        client.get().uri("/revenue").headers(h -> h.setBasicAuth("Ravi", TestUsers.RAVI)).exchange().expectStatus().isForbidden();
    }

    @Test
    void anOutdatedHashIsReStoredAtSignIn() {   // BLUE C10-S2 (RED #87): cost 4 -> cost 10 after one sign-in
        jdbc.update("update app_user set password_hash = ? where username = 'Asha'",
                "{bcrypt}" + new org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder(4).encode(TestUsers.ASHA));
        client.get().uri("/revenue").headers(h -> h.setBasicAuth("Asha", TestUsers.ASHA)).exchange().expectStatus().isOk();
        assertThat(jdbc.queryForObject("select password_hash from app_user where username = 'Asha'", String.class)).startsWith("{bcrypt}$2a$10$");
    }

    @Test
    void everySeededCustomerHasARowAndOnlyRaviALogin() {   // BLUE C10-S2 (RED #91): four rows; Meera has no config-tree file -> no hash -> 401
        assertThat(jdbc.queryForObject("select count(distinct u.username) from app_user u join customer c on c.id = u.customer_id where u.username = c.name", Integer.class)).isEqualTo(4);
        assertThat(jdbc.queryForObject("select count(*) from app_user where username in ('Ravi', 'Meera', 'Sunil', 'Priya') and password_hash is not null", Integer.class)).isEqualTo(1);
        client.get().uri("/revenue").headers(h -> h.setBasicAuth("Meera", TestUsers.RAVI)).exchange().expectStatus().isUnauthorized();
    }
}
