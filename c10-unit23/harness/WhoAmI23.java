package com.tiffinbox.web;

/** c10-unit23/harness/WhoAmI23.java — THE COURSE'S HARNESS, never TiffinBox's (copied into the variant tree "o23" at build time, never into
 *  after/). GET /harness/whoami (any signed-in user, text/plain): who Spring Security holds - the authentication's and the principal's class,
 *  the name, the authority NAMES; for an OIDC user the ID token's claim NAMES (and how many), the non-secret iss / aud, whether a nonce
 *  claim is present (never its value), the userinfo's claim NAMES; the registration id. No claim VALUE but iss, aud and the name is printed. */
@org.springframework.web.bind.annotation.RestController
class WhoAmI23 {
    @org.springframework.web.bind.annotation.GetMapping(value = "/harness/whoami", produces = "text/plain")
    String whoami(org.springframework.security.core.Authentication a) {
        Object p = a.getPrincipal();
        var s = new StringBuilder("authentication=" + a.getClass().getSimpleName() + " name=" + a.getName() + " principal="
                + p.getClass().getSimpleName() + " authorities=" + a.getAuthorities().stream()
                .map(org.springframework.security.core.GrantedAuthority::getAuthority).sorted().toList());
        if (p instanceof org.springframework.security.oauth2.core.oidc.user.OidcUser o) {
            var claims = new java.util.TreeSet<>(o.getIdToken().getClaims().keySet());
            s.append(" idToken.claims(").append(claims.size()).append(")=").append(claims)
             .append(" iss=").append(o.getIdToken().getIssuer()).append(" aud=").append(o.getIdToken().getAudience())
             .append(" nonce=").append(o.getIdToken().getNonce() != null ? "present" : "absent");
            if (o.getUserInfo() != null) {
                var ui = new java.util.TreeSet<>(o.getUserInfo().getClaims().keySet());
                s.append(" userInfo(").append(ui.size()).append(")=").append(ui);
            } else {
                s.append(" userInfo=null");
            }
        }
        if (a instanceof org.springframework.security.oauth2.client.authentication.OAuth2AuthenticationToken t) {
            s.append(" registration=").append(t.getAuthorizedClientRegistrationId());
        }
        return s.append('\n').toString();
    }
}
