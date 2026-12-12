package ev07h;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jdbc.test.autoconfigure.DataJdbcTest;
import org.springframework.context.annotation.Import;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ContextConfiguration;
import org.testcontainers.postgresql.PostgreSQLContainer;
import slice.JdbcSlice;

/** Course 11 unit 07 harness (LABELLED copy only, package ev07h - outside com.tiffinbox) (copied from BLUE C11-S2) (U07): JdbcSlice slice on CfgPg bean container. */
@DataJdbcTest
@ContextConfiguration(classes = JdbcSlice.class)
@Import(CfgPg.class)
class CfgBIT {
    @Autowired JdbcTemplate jdbc;
    @Autowired PostgreSQLContainer postgres;
    @Test void answers() throws Exception {
        try (var c = jdbc.getDataSource().getConnection()) {
            System.out.println("EV07 CFG B JdbcSlice the database: " + c.getMetaData().getURL().replaceAll("localhost:[0-9]+/", "localhost:<port>/") + " · " + c.getMetaData().getDatabaseProductName()
                    + " · container " + postgres.getContainerId().substring(0, 4) + "… · customers " + jdbc.queryForObject("select count(*) from customer", Integer.class));
        }
    }
}
