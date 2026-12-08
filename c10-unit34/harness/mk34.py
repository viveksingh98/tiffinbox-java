#!/usr/bin/env python3
"""mk34.py — c10-unit34 (ev34 2026-12-08): makes the harness tree `th` from a copy of after/ (= the edited c10-tiffinbox). NEVER SHIPPED.
usage: python3 -I mk34.py TREE HARNESS_DIR
Changes (each asserted to apply exactly once):
  1 + Ev34Probe.java (the bean sets, the declared expression handler, the labelled routes /probe/s5b/h/* and /probe/s5b/whoami)
  2 TiffinBoxSecurity: after/'s roleHierarchy() bean stands only while ev34.h is unset or 'shipped' (ConditionalOnExpression added above it)
  3 TiffinBoxSecurity: ONE line above the shipped kitchen line - Ev34Probe.kPaths(env) hasAnyAuthority("OWNER", "KITCHEN") (a path that
    exists nowhere unless ev34.k is set: K, the card's near miss)
  4 TiffinBoxSecurity: two harness lines before anyRequest() - /probe/s5b/h/req hasAuthority(CUSTOMER) (the DSL's: reads the bean) and
    /probe/s5b/h/manual a hand-built AuthorityAuthorizationManager.hasAuthority(CUSTOMER) (as the S5B probe's mktp.py)."""
import os, shutil, sys

tree, h = sys.argv[1:3]
J = os.path.join(tree, "tiffinbox-web/src/main/java/com/tiffinbox/web")


def sub(path, old, new):
    t = open(path).read()
    assert t.count(old) == 1, (path, old[:60], t.count(old))
    open(path, "w").write(t.replace(old, new))


shutil.copy(os.path.join(h, "Ev34Probe.java"), J)
sec = os.path.join(J, "TiffinBoxSecurity.java")
sub(sec, "    @Bean\n    static org.springframework.security.access.hierarchicalroles.RoleHierarchy roleHierarchy() {",
    "    @Bean\n    @org.springframework.boot.autoconfigure.condition.ConditionalOnExpression(\"'${ev34.h:shipped}' == 'shipped'\")   // C10 UNIT 34 HARNESS\n"
    "    static org.springframework.security.access.hierarchicalroles.RoleHierarchy roleHierarchy() {")
sub(sec, '                .requestMatchers("/kitchen").hasAuthority("KITCHEN")\n',
    '                .requestMatchers(Ev34Probe.kPaths(env)).hasAnyAuthority("OWNER", "KITCHEN")   // C10 UNIT 34 HARNESS (K)\n'
    '                .requestMatchers("/kitchen").hasAuthority("KITCHEN")\n')
sub(sec, "                .anyRequest().authenticated())",
    "                // C10 UNIT 34 HARNESS lines\n"
    '                .requestMatchers("/probe/s5b/h/req").hasAuthority("CUSTOMER")\n'
    '                .requestMatchers("/probe/s5b/h/manual").access(org.springframework.security.authorization.AuthorityAuthorizationManager.hasAuthority("CUSTOMER"))\n'
    "                .anyRequest().authenticated())")
print("th made: 1 file + 3 edits")
