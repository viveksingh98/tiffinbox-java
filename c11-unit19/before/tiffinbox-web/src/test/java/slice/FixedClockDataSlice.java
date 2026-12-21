package slice;

import java.time.Instant;
import java.util.Optional;

import org.springframework.boot.SpringBootConfiguration;
import org.springframework.boot.persistence.autoconfigure.EntityScan;
import org.springframework.context.annotation.Bean;
import org.springframework.data.auditing.DateTimeProvider;
import org.springframework.data.jpa.repository.config.EnableJpaAuditing;
import org.springframework.data.jpa.repository.config.EnableJpaRepositories;

/**
 * Course 11, unit 17 (2026-12-14): TiffinBox's data slice with a fixed clock for the auditing stamps - test sources only, never the
 * application's.
 *
 * <p>The same slice as {@link DataSlice} (the entities and the repositories in com.tiffinbox, Spring Data's auditing listener), with
 * one difference: the auditing listener asks the bean named by {@code dateTimeProviderRef} for the time, and that bean always answers
 * {@link #FIXED}, one fixed date and time. So a customer the test saves gets {@code createdAt} and {@code updatedAt} equal to that value, whatever the
 * machine's clock says, and the test can assert the stamps exactly. The application's own clock is not touched: TiffinBoxApp and
 * every other slice keep the system clock.
 *
 * <p>A class of its own rather than a change to DataSlice: the PostgreSQL IT builds its slice from DataSlice, and stays as it was. It
 * lives outside com.tiffinbox for DataSlice's reason: there, TiffinBoxApp's own scan would find it.
 */
@SpringBootConfiguration
@EntityScan("com.tiffinbox")
@EnableJpaRepositories("com.tiffinbox")
@EnableJpaAuditing(dateTimeProviderRef = "fixedAuditingTime")
public class FixedClockDataSlice {

    /** The one date and time every auditing stamp gets in this slice. */
    public static final Instant FIXED = Instant.parse("2026-01-01T00:00:00Z");

    @Bean
    DateTimeProvider fixedAuditingTime() {
        return () -> Optional.of(FIXED);
    }
}
