package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.context.ApplicationContext;

/** BLUE C10-S2 candidate (U14): without the `ldap` profile there is no directory - no LDAP context source, no LDAP auto-configuration. */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = "tiffinbox.shutdown-token=not-the-real-token")
class NoDirectoryByDefaultTest {
    @Autowired ApplicationContext context;

    @Test
    void theDefaultRunHasNoDirectory() {
        assertThat(context.getBeanNamesForType(org.springframework.ldap.core.support.BaseLdapPathContextSource.class)).isEmpty();
        assertThat(context.getBeanNamesForType(org.springframework.ldap.core.ContextSource.class)).isEmpty();
    }
}
