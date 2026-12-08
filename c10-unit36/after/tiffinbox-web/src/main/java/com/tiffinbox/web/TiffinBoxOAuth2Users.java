package com.tiffinbox.web;

import com.tiffinbox.AppUserRepository;
import java.util.LinkedHashSet;
import java.util.Set;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.client.oidc.userinfo.OidcUserRequest;
import org.springframework.security.oauth2.client.oidc.userinfo.OidcUserService;
import org.springframework.security.oauth2.client.userinfo.OAuth2UserService;
import org.springframework.security.oauth2.core.oidc.user.DefaultOidcUser;
import org.springframework.security.oauth2.core.oidc.user.OidcUser;
import org.springframework.stereotype.Component;

/**
 * Course 10, unit 22: the provider's user linked to TiffinBox's own (unit 08's app_user). Spring Security's {@link OidcUserService} signs the
 * user in as the provider describes them - OIDC_USER and one SCOPE_ authority per granted scope, none of them OWNER; this service then
 * looks up the app_user row named by the provider's preferred_username and, when that row exists and is enabled, ADDS the row's
 * authority. A provider user with no row keeps only the provider's authorities (the owner's pages answer 403).
 *
 * <p>The name is matched with case ignored: Keycloak stores and hands back user names in lower case ('asha'), the row is 'Asha' (V8), and
 * H2 compares the primary key as written - findById("asha") finds nothing (measured, OAuth2AccountLinkTest). Spring Security's
 * OAuth2LoginConfigurer uses a bean of this type for the OIDC sign-in when one exists (else a plain OidcUserService), so declaring the
 * bean is the whole wiring; on the default run (no registration) nothing calls it.
 */
@Component
class TiffinBoxOAuth2Users implements OAuth2UserService<OidcUserRequest, OidcUser> {

    private final OidcUserService provider = new OidcUserService();
    private final AppUserRepository users;

    TiffinBoxOAuth2Users(AppUserRepository users) {
        this.users = users;
    }

    @Override
    public OidcUser loadUser(OidcUserRequest request) {
        OidcUser signedIn = provider.loadUser(request);
        String name = signedIn.getPreferredUsername();
        if (name == null) {
            return signedIn;
        }
        return users.findByUsernameIgnoreCase(name)
                .filter(row -> row.isEnabled())
                .map(row -> {
                    Set<GrantedAuthority> authorities = new LinkedHashSet<>(signedIn.getAuthorities());
                    authorities.add(new SimpleGrantedAuthority(row.getAuthority()));
                    String nameKey = request.getClientRegistration().getProviderDetails().getUserInfoEndpoint().getUserNameAttributeName();
                    return (OidcUser) new DefaultOidcUser(authorities, signedIn.getIdToken(), signedIn.getUserInfo(),
                            nameKey == null || nameKey.isEmpty() ? "sub" : nameKey);
                })
                .orElse(signedIn);
    }
}
