package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import java.net.http.HttpRequest;
import java.util.Arrays;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.boot.web.server.context.WebServerApplicationContext;
import org.springframework.context.ApplicationContext;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.transaction.AfterTransaction;
import org.springframework.test.context.transaction.BeforeTransaction;
import org.springframework.transaction.annotation.Transactional;

/** EV14 HARNESS (labelled; in com.tiffinbox.web ONLY because it needs the package-private SignedIn / TestUsers - no @Configuration, no
 *  @Component, and it prints that the app's scan holds no bean of an Ev14h type): E14-P RANDOM_PORT + @Transactional. */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = "tiffinbox.shutdown-token=not-the-real-token")
@Transactional
class Ev14hPortTxTest {
    @Autowired JdbcTemplate jdbc;
    @Autowired ApplicationContext ctx;
    @LocalServerPort int port;

    private int rows() { return jdbc.queryForObject("select count(*) from customer where name = 'Port Kavya'", Integer.class); }

    @BeforeTransaction void before() { System.out.println("EV14P before the test's transaction: Port Kavya rows " + rows()); }

    @AfterTransaction void after() {
        System.out.println("EV14P after the test's rollback: Port Kavya rows " + rows());
        int d = jdbc.update("delete from customer where name = 'Port Kavya'");
        System.out.println("EV14P CLEANUP deleted " + d + " · Port Kavya rows after the cleanup " + rows());
        assertThat(rows()).isZero();
    }

    @Test
    void theServersWriteIsNotTheTestsTransaction() throws Exception {
        System.out.println("EV14P started web server " + ((WebServerApplicationContext) ctx).getWebServer().getClass().getName()
                + " · port shape " + (String.valueOf(port).matches("[0-9]{2,5}") ? "<port>" : "BAD"));
        System.out.println("EV14P beans whose class name starts with Ev14h in the app's context: " + Arrays.stream(ctx.getBeanDefinitionNames()).filter(n -> { Class<?> t = ctx.getType(n); return t != null && t.getSimpleName().startsWith("Ev14h"); }).count());
        SignedIn as = new SignedIn(port);
        int status = as.send(HttpRequest.newBuilder(as.uri("/customers")).header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString("{\"name\":\"Port Kavya\",\"mealsPerDay\":1,\"pricePerMeal\":100,\"mealType\":\"VEG\"}")), "POST").statusCode();
        System.out.println("EV14P POST /customers over the socket: " + status + " · Port Kavya rows seen inside the test's transaction " + rows());
        assertThat(status).isEqualTo(201);
    }
}
