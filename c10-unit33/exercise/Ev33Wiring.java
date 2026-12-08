package com.tiffinbox.web;

import org.springframework.context.annotation.Configuration;

/**
 * Course 10, unit 33 exercise (the broken start). The ACL module's beans live in the harness (ProbeS5B.Acl, started with
 * --probe.s5b.acl=on): the list's service, its lookup, its cache and an AclPermissionEvaluator registered as a PermissionEvaluator bean.
 * Ravi asks for his own record on the labelled ACL route /probe/s5b/acl/Ravi and gets four oh three, though the list holds his entry.
 * Wire the list so his own entry counts. This file is yours: add what is missing here.
 */
@Configuration(proxyBeanMethods = false)
class Ev33Wiring {
}
