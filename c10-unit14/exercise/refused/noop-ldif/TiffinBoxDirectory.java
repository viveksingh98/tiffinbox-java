package com.tiffinbox.web;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.config.ldap.LdapBindAuthenticationManagerFactory;
import org.springframework.security.ldap.DefaultSpringSecurityContextSource;
import org.springframework.security.ldap.userdetails.DefaultLdapAuthoritiesPopulator;

/** BLUE C10-S2 candidate for Course 10, unit 14: with the `ldap` profile, sign-in is a BIND against a directory (the directory checks the
 * password); its groups become authorities (cn=owner -> OWNER). TiffinBox's own users table is untouched; the default run has no directory. */
@Configuration(proxyBeanMethods = false)
@Profile("ldap")
class TiffinBoxDirectory {

    @Bean
    DefaultSpringSecurityContextSource directory(@Value("${tiffinbox.ldap.url}") String url) {
        return new DefaultSpringSecurityContextSource(url);
    }

    @Bean
    AuthenticationManager directorySignIn(DefaultSpringSecurityContextSource directory) {
        // PLANT (BLUE C10-S2): password comparison - TiffinBox reads the stored userPassword and checks it with the delegating encoder
        org.springframework.security.config.ldap.LdapPasswordComparisonAuthenticationManagerFactory bind = new org.springframework.security.config.ldap.LdapPasswordComparisonAuthenticationManagerFactory(directory, org.springframework.security.crypto.factory.PasswordEncoderFactories.createDelegatingPasswordEncoder());
        bind.setUserDnPatterns("uid={0},ou=people");
        DefaultLdapAuthoritiesPopulator groups = new DefaultLdapAuthoritiesPopulator(directory, "ou=groups");
        groups.setGroupSearchFilter("(member={0})");
        groups.setRolePrefix("");
        groups.setConvertToUpperCase(true);
        bind.setLdapAuthoritiesPopulator(groups);
        return bind.createAuthenticationManager();
    }
}
