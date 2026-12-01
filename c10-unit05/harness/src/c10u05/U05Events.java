package c10u05;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.event.EventListener;
import org.springframework.security.authentication.event.AbstractAuthenticationEvent;
import org.springframework.security.authorization.SpringAuthorizationEventPublisher;
import org.springframework.security.authorization.event.AuthorizationEvent;

/**
 * Course 10, unit 05 — THE HARNESS'S event listener (never TiffinBox's; on the class path of the receipt's JVMs only, beside the jar).
 * It prints one line per Spring Security event it receives: the event's CLASS and the principal's NAME — never getCredentials(), never
 * getDetails() (the details carry the session id). Ported from the Section 1 probe's ProbeSec (s1-probe-2026-11-29) and BLUE's u05m.sh.
 *
 * <p>The nested configuration is the harness pair's second half: with {@code --c10u05.authz-events=true} it declares a
 * {@code SpringAuthorizationEventPublisher} bean — the bean a {@code @PreAuthorize} handler's denials need before they are published.
 */
@Configuration(proxyBeanMethods = false)
public class U05Events {

    @EventListener
    public void authentication(AbstractAuthenticationEvent e) {
        System.out.println("C10U05 event " + e.getClass().getSimpleName() + " name=" + e.getAuthentication().getName());
    }

    @EventListener
    public void authorization(AuthorizationEvent e) {
        System.out.println("C10U05 event " + e.getClass().getSimpleName() + " granted=" + e.getAuthorizationResult().isGranted()
                + " name=" + e.getAuthentication().get().getName());
    }

    @Configuration(proxyBeanMethods = false)
    @ConditionalOnProperty("c10u05.authz-events")
    static class Publisher {
        @Bean
        SpringAuthorizationEventPublisher authorizationEventPublisher(ApplicationEventPublisher publisher) {
            return new SpringAuthorizationEventPublisher(publisher);
        }
    }
}
