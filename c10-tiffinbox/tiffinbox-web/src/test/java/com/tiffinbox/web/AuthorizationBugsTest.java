package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import java.net.URI;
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
 * Course 10, unit 35: the top failure modes, each with its witness - the whole application on H2 in memory over a socket, every write
 * with its own session's CSRF token (SignedIn), so a 403 here is authorization's, never CsrfFilter's. The witness of a refused write is
 * the row read back with JdbcTemplate (the stored value unchanged, no new row); no test counts a fixed number of rows (other tests in
 * the same context add customers and pauses) - only the change a request made. Users: Asha (OWNER) and Ravi (CUSTOMER) from TestUsers.
 */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT,
        properties = "tiffinbox.shutdown-token=not-the-real-token")
class AuthorizationBugsTest {

    @LocalServerPort int port;
    @Autowired JdbcTemplate jdbc;

    HttpResponse<String> send(SignedIn as, String method, String path, String type, String body, String key) throws Exception {
        HttpRequest.Builder b = HttpRequest.newBuilder(as.uri(path))
                .method(method, body == null ? HttpRequest.BodyPublishers.noBody() : HttpRequest.BodyPublishers.ofString(body));
        if (type != null) b.header("Content-Type", type);
        if (key != null) b.header("Idempotency-Key", "\"" + key + "\"");
        b.header("Accept", "application/json");
        return as.send(b, method);
    }

    HttpResponse<String> get(SignedIn as, String path) throws Exception {
        return send(as, "GET", path, null, null, null);
    }

    int price(String name) {
        return jdbc.queryForObject("SELECT price_per_meal FROM customer WHERE name = ?", Integer.class, name);
    }

    int meals(String name) {
        return jdbc.queryForObject("SELECT meals_per_day FROM customer WHERE name = ?", Integer.class, name);
    }

    String mealType(String name) {
        return jdbc.queryForObject("SELECT meal_type FROM customer WHERE name = ?", String.class, name);
    }

    int pausesOf(String name) {
        return jdbc.queryForObject("SELECT COUNT(*) FROM pause p JOIN customer c ON c.id = p.customer_id WHERE c.name = ?", Integer.class, name);
    }

    int customersNamed(String name) {
        return jdbc.queryForObject("SELECT COUNT(*) FROM customer WHERE name = ?", Integer.class, name);
    }

    static String fresh() {
        return "u35-" + UUID.randomUUID().toString().substring(0, 8);
    }

    SignedIn ravi() throws Exception {
        return new SignedIn(port, "Ravi", TestUsers.RAVI);
    }

    /** IDOR on a read: Meera's record and the old list are refused to Ravi; his own record and the owner's reads stay. */
    @Test
    void raviIsRefusedMeerasRecord() throws Exception {
        SignedIn ravi = ravi();
        assertThat(get(ravi, "/api/v1/customers/Meera").statusCode()).as("Ravi GET Meera's record").isEqualTo(403);
        assertThat(get(ravi, "/api/v1/customers/Ravi").statusCode()).as("Ravi GET his own record").isEqualTo(200);
        assertThat(get(ravi, "/customers").statusCode()).as("Ravi GET /customers (the old list)").isEqualTo(403);
        assertThat(get(new SignedIn(port), "/api/v1/customers/Meera").statusCode()).as("Asha GET Meera's record").isEqualTo(200);
    }

    /** IDOR on a write: Ravi's pause on Meera is refused at the chain - no pause row - and a pause of hers is refused to him by its id. */
    @Test
    void raviIsRefusedAPauseOnMeera() throws Exception {
        SignedIn ravi = ravi();
        int before = pausesOf("Meera");
        var r = send(ravi, "POST", "/api/v1/customers/Meera/pauses?days=2", null, null, fresh());
        assertThat(r.statusCode()).as("Ravi POST a pause on Meera, his own key").isEqualTo(403);
        assertThat(pausesOf("Meera")).as("Meera's pauses after Ravi's request").isEqualTo(before);
        var mine = send(new SignedIn(port), "POST", "/api/v1/customers/Meera/pauses?days=2", null, null, fresh());
        assertThat(mine.statusCode()).as("Asha POST a pause on Meera").isEqualTo(201);
        String path = URI.create(mine.headers().firstValue("Location").orElseThrow()).getPath();
        assertThat(get(ravi, path).statusCode()).as("Ravi GET Meera's pause by its id").isEqualTo(403);
    }

    /** Broken function-level access: Ravi's own price is the owner's (403, stored unchanged); his own meal type stays his; another's row is refused. */
    @Test
    void raviCannotSetHisOwnPrice() throws Exception {
        SignedIn ravi = ravi();
        int price = price("Ravi");
        var r = send(ravi, "PATCH", "/api/v1/customers/Ravi", "application/merge-patch+json", "{\"pricePerMeal\":1}", null);
        assertThat(r.statusCode()).as("Ravi PATCH his own pricePerMeal").isEqualTo(403);
        assertThat(r.body()).contains("only the owner sets a price");
        assertThat(price("Ravi")).as("Ravi's stored price").isEqualTo(price);
        var jp = send(ravi, "PATCH", "/api/v1/customers/Ravi", "application/json-patch+json", "[{\"op\":\"replace\",\"path\":\"/pricePerMeal\",\"value\":2}]", null);
        assertThat(jp.statusCode()).as("Ravi JSON Patch his own pricePerMeal").isEqualTo(403);
        assertThat(price("Ravi")).as("Ravi's stored price").isEqualTo(price);
        String type = mealType("Ravi");
        var own = send(ravi, "PATCH", "/api/v1/customers/Ravi", "application/merge-patch+json", "{\"mealType\":\"VEGAN\"}", null);
        assertThat(own.statusCode()).as("Ravi PATCH his own mealType").isEqualTo(200);
        assertThat(mealType("Ravi")).isEqualTo("VEGAN");
        assertThat(send(ravi, "PATCH", "/api/v1/customers/Ravi", "application/merge-patch+json", "{\"mealType\":\"" + type + "\"}", null).statusCode())
                .as("Ravi PATCH his own mealType back").isEqualTo(200);
        int meals = meals("Meera");
        var other = send(ravi, "PATCH", "/api/v1/customers/Meera", "application/merge-patch+json", "{\"mealsPerDay\":" + (meals + 1) + "}", null);
        assertThat(other.statusCode()).as("Ravi PATCH Meera's row").isEqualTo(403);
        assertThat(meals("Meera")).as("Meera's stored mealsPerDay").isEqualTo(meals);
    }

    /** Broken function-level access: adding customers (JSON and the import) and starting a run are the owner's - and no row appears. */
    @Test
    void raviIsRefusedTheOwnersWrites() throws Exception {
        SignedIn ravi = ravi();
        String n = fresh();
        var json = send(ravi, "POST", "/customers", "application/json",
                "{\"name\":\"" + n + "\",\"mealsPerDay\":1,\"pricePerMeal\":50,\"mealType\":\"VEG\"}", null);
        assertThat(json.statusCode()).as("Ravi POST /customers").isEqualTo(403);
        assertThat(customersNamed(n)).isZero();
        String m = fresh();
        var imp = send(ravi, "POST", "/customers/import", "multipart/form-data; boundary=u35",
                "--u35\r\nContent-Disposition: form-data; name=\"file\"; filename=\"a.csv\"\r\nContent-Type: text/csv\r\n\r\n" + m + ",1,50,VEG\r\n--u35--\r\n", null);
        assertThat(imp.statusCode()).as("Ravi POST /customers/import").isEqualTo(403);
        assertThat(customersNamed(m)).isZero();
        assertThat(send(ravi, "POST", "/api/v1/billing-runs", null, null, null).statusCode()).as("Ravi POST /api/v1/billing-runs").isEqualTo(403);
    }

    /** IDOR on a read: the run Asha started is refused to Ravi (every customer's bill is in it); Asha reads it. */
    @Test
    void raviIsRefusedARun() throws Exception {
        SignedIn asha = new SignedIn(port);
        var run = send(asha, "POST", "/api/v1/billing-runs", null, null, null);
        assertThat(run.statusCode()).as("Asha POST /api/v1/billing-runs").isEqualTo(202);
        String path = URI.create(run.headers().firstValue("Location").orElseThrow()).getPath();
        assertThat(get(ravi(), path).statusCode()).as("Ravi GET the run Asha started").isEqualTo(403);
        assertThat(get(asha, path).statusCode()).as("Asha GET her run").isEqualTo(200);
    }

    /** The key is its caller's: Asha (allowed on Ravi's pauses) repeating Ravi's key is 422 in TiffinBox's words; Ravi's own repeat replays. */
    @Test
    void ashaReplayingRavisKeyIs422() throws Exception {
        SignedIn ravi = ravi();
        String key = fresh();
        int before = pausesOf("Ravi");
        var first = send(ravi, "POST", "/api/v1/customers/Ravi/pauses?days=1", null, null, key);
        assertThat(first.statusCode()).as("Ravi POST a pause on himself").isEqualTo(201);
        var asha = send(new SignedIn(port), "POST", "/api/v1/customers/Ravi/pauses?days=1", null, null, key);
        assertThat(asha.statusCode()).as("Asha, the same request with Ravi's key").isEqualTo(422);
        assertThat(asha.body()).contains("This Idempotency-Key was first used with a different request.");
        var again = send(ravi, "POST", "/api/v1/customers/Ravi/pauses?days=1", null, null, key);
        assertThat(again.statusCode()).as("Ravi repeats his own request").isEqualTo(201);
        assertThat(again.headers().firstValue("Location")).isEqualTo(first.headers().firstValue("Location"));
        assertThat(pausesOf("Ravi")).as("Ravi's pauses after the three requests").isEqualTo(before + 1);
    }
}
