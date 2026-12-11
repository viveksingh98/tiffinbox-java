package probe01;

import com.tiffinbox.TiffinBoxProperties;
import com.tiffinbox.jdbc.JdbcNames;
import org.junit.jupiter.api.Test;
import org.springframework.boot.autoconfigure.EnableAutoConfiguration;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.boot.persistence.autoconfigure.EntityScan;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.cache.annotation.EnableCaching;
import org.springframework.context.annotation.ComponentScan;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.FilterType;
import org.springframework.context.annotation.Import;
import org.springframework.data.jdbc.repository.config.EnableJdbcRepositories;
import org.springframework.data.jpa.repository.config.EnableJpaAuditing;
import org.springframework.data.jpa.repository.config.EnableJpaRepositories;

/** Course 11 unit 01 - THE EXERCISE, a NEAR MISS: NONE, TiffinBoxApp and TiffinBoxSecurity left out of the scan - but TiffinBoxCodes
 *  stays, and it needs TiffinBoxSecurity's UserDetailsService: still refused. */
@SpringBootTest(classes = ProbeEnvNoneTest.NoWebServer.class, webEnvironment = WebEnvironment.NONE, properties = "tiffinbox.shutdown-token=not-the-real-token")
class ProbeEnvNoneTest {

    @Configuration
    @EnableAutoConfiguration
    @ComponentScan(basePackages = "com.tiffinbox", excludeFilters = @ComponentScan.Filter(type = FilterType.REGEX,
            pattern = "com\\.tiffinbox\\.web\\.TiffinBox(App|Security)"))
    @EnableConfigurationProperties(TiffinBoxProperties.class)
    @EntityScan("com.tiffinbox")
    @EnableJpaRepositories("com.tiffinbox")
    @EnableJdbcRepositories("com.tiffinbox.jdbc")
    @Import(JdbcNames.class)
    @EnableJpaAuditing
    @EnableCaching
    static class NoWebServer { }

    @Test void starts() { }
}
