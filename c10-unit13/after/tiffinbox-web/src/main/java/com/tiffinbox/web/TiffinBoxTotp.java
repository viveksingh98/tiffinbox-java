package com.tiffinbox.web;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.nio.ByteBuffer;
import java.time.Clock;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.concurrent.ConcurrentHashMap;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import org.springframework.core.env.Environment;
import org.springframework.http.HttpMethod;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.authentication.AuthenticationProvider;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.authentication.InsufficientAuthenticationException;
import org.springframework.security.authentication.LockedException;
import org.springframework.security.authentication.ProviderManager;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.FactorGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.web.authentication.AbstractAuthenticationProcessingFilter;
import org.springframework.security.web.authentication.SavedRequestAwareAuthenticationSuccessHandler;
import org.springframework.security.web.authentication.session.ChangeSessionIdAuthenticationStrategy;
import org.springframework.security.web.authentication.session.CompositeSessionAuthenticationStrategy;
import org.springframework.security.web.context.HttpSessionSecurityContextRepository;
import org.springframework.security.web.csrf.CsrfAuthenticationStrategy;
import org.springframework.security.web.csrf.CsrfToken;
import org.springframework.security.web.csrf.HttpSessionCsrfTokenRepository;
import org.springframework.security.web.servlet.util.matcher.PathPatternRequestMatcher;

/**
 * Course 10, unit 12: a second factor - a time-based one-time password (RFC 6238) written by hand, no library. Spring Security 7.1.3 ships
 * the factor model (each sign-in carries a factor authority) but no TOTP: TiffinBox writes the four pieces - the code check (RFC 6238 /
 * RFC 4226 over {@code javax.crypto.Mac}), the provider (adds {@code FACTOR_TOTP} to the authorities the password already earned), the
 * processing filter ({@code POST /login/totp}) and the page ({@code GET /login/totp}). The per-user secret is a config-tree file
 * ({@code secrets/tiffinbox/totp/<lower-case name>}, base32, generated for each run, never committed).
 */
final class TiffinBoxTotp {

    static final String FACTOR_TOTP = "FACTOR_TOTP";

    private TiffinBoxTotp() { }

    /** RFC 4226 section 5.3 with RFC 6238's counter: HMAC-SHA1 over the step, dynamic truncation, six digits. */
    static int code(byte[] key, long step) {
        try {
            Mac mac = Mac.getInstance("HmacSHA1");
            mac.init(new SecretKeySpec(key, "HmacSHA1"));
            byte[] h = mac.doFinal(ByteBuffer.allocate(8).putLong(step).array());
            int o = h[h.length - 1] & 0x0f;
            int bin = ((h[o] & 0x7f) << 24) | ((h[o + 1] & 0xff) << 16) | ((h[o + 2] & 0xff) << 8) | (h[o + 3] & 0xff);
            return bin % 1_000_000;
        } catch (java.security.GeneralSecurityException e) {
            throw new IllegalStateException(e);
        }
    }

    /** RFC 4648 base32 (A-Z, 2-7), the alphabet authenticator apps read; padding and spaces ignored. */
    static byte[] base32(String s) {
        String a = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567";
        ByteBuffer out = ByteBuffer.allocate(s.length() * 5 / 8 + 1);
        int buffer = 0, bits = 0;
        for (char c : s.toUpperCase(Locale.ROOT).toCharArray()) {
            if (c == '=' || c == ' ') continue;
            int v = a.indexOf(c);
            if (v < 0) throw new IllegalArgumentException("not base32");
            buffer = (buffer << 5) | v;
            bits += 5;
            if (bits >= 8) { out.put((byte) (buffer >> (bits - 8))); bits -= 8; }
        }
        byte[] b = new byte[out.position()];
        out.flip().get(b);
        return b;
    }

    /** The authentication the code page submits: who is already signed in (the password's factor) and the six digits typed. */
    static final class TotpCodeToken extends UsernamePasswordAuthenticationToken {
        final Authentication signedIn;
        TotpCodeToken(Authentication signedIn, String code) { super(signedIn.getName(), code); this.signedIn = signedIn; }
    }

    /** RFC 6238 as configured: the step and how many steps back a code may be (section 5.2), named, never typed twice. */
    static final int STEP_SECONDS = 30;
    static final int STEPS_BACK = 1;
    /** RFC 4226 section 7.3, throttling at the server: this many wrong codes in a row (a used code is not counted) lock the user's code step. */
    static final int MAX_WRONG_CODES = 5;

    /**
     * The provider: the code for this step (or one step back), each step accepted once per user, and a limit on wrong codes per user.
     * Both memories are per user, in memory, per JVM (a restart clears them); one {@code compute} per user decides atomically, so two
     * requests carrying the same code cannot both pass.
     */
    static final class TotpProvider implements AuthenticationProvider {
        private record State(long lastStep, int wrong) { }
        private final Environment env;
        private final Clock clock;
        private final ConcurrentHashMap<String, State> users = new ConcurrentHashMap<>();
        TotpProvider(Environment env, Clock clock) { this.env = env; this.clock = clock; }

        @Override
        public Authentication authenticate(Authentication authentication) {
            TotpCodeToken t = (TotpCodeToken) authentication;
            String secret = env.getProperty("tiffinbox.totp." + t.getName().toLowerCase(Locale.ROOT));
            if (secret == null || secret.isBlank()) throw new BadCredentialsException("no second factor enrolled");
            String typed = String.valueOf(t.getCredentials()).strip();
            byte[] key = base32(secret.strip());
            long now = clock.millis() / 1000 / STEP_SECONDS;
            String[] verdict = {"wrong code"};
            users.compute(t.getName(), (name, s) -> {
                State st = s == null ? new State(Long.MIN_VALUE, 0) : s;
                if (st.wrong() >= MAX_WRONG_CODES) { verdict[0] = "locked"; return st; }
                long matched = Long.MIN_VALUE;
                if (typed.matches("[0-9]{6}")) {
                    for (long step = now; step >= now - STEPS_BACK; step--) if (code(key, step) == Integer.parseInt(typed)) { matched = step; break; }
                }
                if (matched != Long.MIN_VALUE && matched > st.lastStep()) { verdict[0] = null; return new State(matched, 0); }
                if (matched != Long.MIN_VALUE) { verdict[0] = "code already used"; return st; }   // a replay is refused, not a guess
                int wrong = st.wrong() + 1;
                if (wrong >= MAX_WRONG_CODES) verdict[0] = "locked";
                return new State(st.lastStep(), wrong);
            });
            if ("locked".equals(verdict[0])) throw new LockedException("too many wrong codes - the second factor is locked");
            if (verdict[0] != null) throw new BadCredentialsException(verdict[0]);
            var authorities = new ArrayList<GrantedAuthority>(t.signedIn.getAuthorities());
            authorities.add(FactorGrantedAuthority.fromAuthority(FACTOR_TOTP));
            return UsernamePasswordAuthenticationToken.authenticated(t.signedIn.getPrincipal(), null, authorities);
        }

        @Override
        public boolean supports(Class<?> type) { return TotpCodeToken.class.isAssignableFrom(type); }
    }

    /** The processing filter Spring Security does not ship for TOTP: POST /login/totp, only for someone already signed in. */
    static final class TotpFilter extends AbstractAuthenticationProcessingFilter {
        TotpFilter(TotpProvider provider) {
            super(PathPatternRequestMatcher.withDefaults().matcher(HttpMethod.POST, "/login/totp"));
            setAuthenticationManager(new ProviderManager(provider));
            setSecurityContextRepository(new HttpSessionSecurityContextRepository());
            // once the second factor is in: a new session id AND a new CSRF token, as every sign-in through the DSL does
            // (a fixation at elevation is still a fixation; a token issued before the elevation must not outlive it)
            setSessionAuthenticationStrategy(new CompositeSessionAuthenticationStrategy(List.of(new ChangeSessionIdAuthenticationStrategy(),
                    new CsrfAuthenticationStrategy(new HttpSessionCsrfTokenRepository()))));
            setAuthenticationSuccessHandler(new SavedRequestAwareAuthenticationSuccessHandler());
            // a wrong code: back to the page; the limit reached: the password session ends too, and the code step stays locked
            setAuthenticationFailureHandler((request, response, e) -> {
                if (e instanceof LockedException) {
                    var session = request.getSession(false);
                    if (session != null) session.invalidate();
                    response.sendRedirect("/login?locked");
                } else {
                    response.sendRedirect("/login/totp?error");
                }
            });
        }

        @Override
        public Authentication attemptAuthentication(HttpServletRequest request, HttpServletResponse response) {
            Authentication current = SecurityContextHolder.getContext().getAuthentication();
            if (current == null || !current.isAuthenticated() || current instanceof AnonymousAuthenticationToken) {
                throw new InsufficientAuthenticationException("sign in with your password first");
            }
            String code = request.getParameter("code");
            return getAuthenticationManager().authenticate(new TotpCodeToken(current, code == null ? "" : code));
        }
    }

    /** The page: one field and the CSRF token (CSRF stays on, S10.22) - a filter page, like Spring Security's own sign-in pages, so Course 9's
     * API document stays the committed one; it sits after the authorization filter, so only someone signed in sees it. */
    static final class TotpPageFilter extends org.springframework.web.filter.OncePerRequestFilter {
        @Override
        protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, jakarta.servlet.FilterChain chain)
                throws jakarta.servlet.ServletException, java.io.IOException {
            if (!"GET".equals(request.getMethod()) || !"/login/totp".equals(request.getRequestURI())) { chain.doFilter(request, response); return; }
            CsrfToken csrf = (CsrfToken) request.getAttribute(CsrfToken.class.getName());
            String error = request.getParameter("error") != null ? "<p>That code was not accepted.</p>" : "";
            response.setContentType("text/html;charset=UTF-8");
            response.getWriter().write("<!DOCTYPE html><html><head><title>TiffinBox - second factor</title></head><body><h1>Your authenticator's code</h1>" + error
                    + "<form method=\"post\" action=\"/login/totp\"><input name=\"code\" inputmode=\"numeric\" autocomplete=\"one-time-code\">"
                    + "<input type=\"hidden\" name=\"" + csrf.getParameterName() + "\" value=\"" + csrf.getToken() + "\">"
                    + "<button type=\"submit\">Verify</button></form></body></html>");
        }
    }
}
