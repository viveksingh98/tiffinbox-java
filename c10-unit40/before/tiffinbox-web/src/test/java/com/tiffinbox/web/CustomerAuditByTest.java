package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.jdbc.core.JdbcTemplate;

/**
 * Course 10, unit 06: who added a customer and who changed it last - V7's created_by and updated_by, filled by TiffinBoxAuditor from
 * the signed-in principal - on the whole application, H2 in memory, over HTTP (CustomerPatchesTest's shape). Asha adds; Ravi is refused
 * her customer and patches his own row (Course 10, unit 35); the JSON can neither show nor set either column; the four seeded rows keep
 * NULL created_by. Each test adds its own customer under a fresh name.
 */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT,
        properties = "tiffinbox.shutdown-token=not-the-real-token")
class CustomerAuditByTest {

    @LocalServerPort int port;
    @Autowired JdbcTemplate jdbc;

    HttpResponse<String> send(SignedIn as, String method, String path, String type, String body) throws Exception {
        HttpRequest.Builder b = HttpRequest.newBuilder(as.uri(path))
                .method(method, body == null ? HttpRequest.BodyPublishers.noBody() : HttpRequest.BodyPublishers.ofString(body));
        if (type != null) b.header("Content-Type", type);
        return as.send(b, method);
    }

    String by(String name) {
        return jdbc.queryForObject("SELECT coalesce(created_by, 'NULL') || '/' || coalesce(updated_by, 'NULL') FROM customer WHERE name = ?",
                String.class, name);
    }

    String add(SignedIn as, String extra) throws Exception {
        String name = "a-" + UUID.randomUUID().toString().substring(0, 8);
        var r = send(as, "POST", "/customers", "application/json",
                "{\"name\":\"" + name + "\",\"mealsPerDay\":1,\"pricePerMeal\":120,\"mealType\":\"VEG\"" + extra + "}");
        assertThat(r.statusCode()).isEqualTo(201);
        assertThat(r.body()).doesNotContain("createdBy", "updatedBy");
        return name;
    }

    @Test
    void ashaAddsRaviChanges() throws Exception {
        SignedIn asha = new SignedIn(port);
        String n = add(asha, "");
        assertThat(by(n)).isEqualTo("Asha/Asha");
        SignedIn ravi = new SignedIn(port, "Ravi", TestUsers.RAVI);
        // Course 10, unit 35: a customer patches his own row only - Asha's new customer is refused to Ravi, and its columns stay hers
        var refused = send(ravi, "PATCH", "/api/v1/customers/" + n, "application/merge-patch+json", "{\"mealsPerDay\":2}");
        assertThat(refused.statusCode()).isEqualTo(403);
        assertThat(by(n)).isEqualTo("Asha/Asha");
        // his own row: changed and changed back (the seeded values stay), and updated_by names him
        var r = send(ravi, "PATCH", "/api/v1/customers/Ravi", "application/merge-patch+json", "{\"mealsPerDay\":3}");
        assertThat(r.statusCode()).isEqualTo(200);
        assertThat(r.body()).doesNotContain("createdBy", "updatedBy");
        assertThat(send(ravi, "PATCH", "/api/v1/customers/Ravi", "application/merge-patch+json", "{\"mealsPerDay\":2}").statusCode()).isEqualTo(200);
        assertThat(by("Ravi")).isEqualTo("NULL/Ravi");
    }

    @Test
    void theJsonCannotSetThem() throws Exception {
        SignedIn asha = new SignedIn(port);
        String n = add(asha, ",\"createdBy\":\"Ravi\",\"updatedBy\":\"Ravi\"");
        assertThat(by(n)).isEqualTo("Asha/Asha");
        var r = send(asha, "PATCH", "/api/v1/customers/" + n, "application/merge-patch+json", "{\"createdBy\":\"Ravi\",\"mealsPerDay\":3}");
        assertThat(r.statusCode()).isEqualTo(422);
        assertThat(by(n)).isEqualTo("Asha/Asha");
    }

    @Test
    void theSeededFourKeepNull() {
        assertThat(jdbc.queryForList("SELECT name FROM customer WHERE name IN ('Ravi', 'Meera', 'Sunil', 'Priya') AND created_by IS NULL",
                String.class)).containsExactlyInAnyOrder("Ravi", "Meera", "Sunil", "Priya");
    }
}
