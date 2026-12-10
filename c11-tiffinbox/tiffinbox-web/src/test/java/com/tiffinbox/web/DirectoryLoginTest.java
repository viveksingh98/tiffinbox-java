package com.tiffinbox.web;

import com.unboundid.ldap.listener.InMemoryDirectoryServer;
import com.unboundid.ldap.listener.InMemoryDirectoryServerConfig;
import com.unboundid.ldap.listener.InMemoryListenerConfig;
import java.net.InetAddress;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.resttestclient.autoconfigure.AutoConfigureRestTestClient;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.client.RestTestClient;

/** BLUE C10-S2 candidate (U14): the `ldap` profile signs in by bind against an in-memory directory (UnboundID, this JVM, loopback, any port);
 * passwords are TestUsers' generated values, written into the directory in memory only (no LDIF file). */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = "tiffinbox.shutdown-token=not-the-real-token")
@AutoConfigureRestTestClient
@ActiveProfiles("ldap")
class DirectoryLoginTest {

    static InMemoryDirectoryServer server;
    /** Asha's DIRECTORY password differs from her table password: a 200 with it (and a 401 with the table's) proves the directory answered. */
    static final String DIRECTORY_ASHA = new StringBuilder(TestUsers.ASHA).reverse().toString();

    @BeforeAll
    static void directory() throws Exception {
        InMemoryDirectoryServerConfig cfg = new InMemoryDirectoryServerConfig("dc=tiffinbox,dc=local");
        cfg.setSchema(null);
        cfg.setListenerConfigs(InMemoryListenerConfig.createLDAPConfig("ldap", InetAddress.getLoopbackAddress(), 0, null));
        server = new InMemoryDirectoryServer(cfg);
        server.add("dn: dc=tiffinbox,dc=local", "objectClass: top", "objectClass: domain", "dc: tiffinbox");
        server.add("dn: ou=people,dc=tiffinbox,dc=local", "objectClass: organizationalUnit", "ou: people");
        server.add("dn: ou=groups,dc=tiffinbox,dc=local", "objectClass: organizationalUnit", "ou: groups");
        server.add("dn: uid=Asha,ou=people,dc=tiffinbox,dc=local", "objectClass: inetOrgPerson", "uid: Asha", "cn: Asha", "sn: Asha", "userPassword: " + DIRECTORY_ASHA);
        server.add("dn: uid=Ravi,ou=people,dc=tiffinbox,dc=local", "objectClass: inetOrgPerson", "uid: Ravi", "cn: Ravi", "sn: Ravi", "userPassword: " + TestUsers.RAVI);
        server.add("dn: cn=owner,ou=groups,dc=tiffinbox,dc=local", "objectClass: groupOfNames", "cn: owner", "member: uid=Asha,ou=people,dc=tiffinbox,dc=local");
        server.add("dn: cn=customer,ou=groups,dc=tiffinbox,dc=local", "objectClass: groupOfNames", "cn: customer", "member: uid=Ravi,ou=people,dc=tiffinbox,dc=local");
        server.startListening();
    }

    @AfterAll
    static void stop() { server.shutDown(true); }

    @DynamicPropertySource
    static void url(DynamicPropertyRegistry r) {
        r.add("tiffinbox.ldap.url", () -> "ldap://127.0.0.1:" + server.getListenPort() + "/dc=tiffinbox,dc=local");
    }

    @Autowired RestTestClient client;

    @Test
    void theDirectoryChecksAshasPasswordAndHerGroupIsOwner() {
        client.get().uri("/revenue").headers(h -> h.setBasicAuth("Asha", DIRECTORY_ASHA)).exchange().expectStatus().isOk();
    }

    @Test
    void theTablesPasswordNoLongerSignsAshaIn() {
        client.get().uri("/revenue").headers(h -> h.setBasicAuth("Asha", TestUsers.ASHA)).exchange().expectStatus().isUnauthorized();
    }

    @Test
    void raviIsACustomerInTheDirectory() {
        client.get().uri("/revenue").headers(h -> h.setBasicAuth("Ravi", TestUsers.RAVI)).exchange().expectStatus().isForbidden();
    }

    @Test
    void aWrongPasswordIsRefusedByTheDirectory() {
        client.get().uri("/revenue").headers(h -> h.setBasicAuth("Asha", TestUsers.RAVI)).exchange().expectStatus().isUnauthorized();   // wrong password
    }
}
