package com.tiffinbox.web;

import java.lang.annotation.Documented;
import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

import org.springframework.boot.test.context.SpringBootTest;

/**
 * Course 11, unit 04: the suite's shared full-context configuration, named once. A test class that carries this annotation gets
 * exactly what the plain line gave it - the whole application (TiffinBoxApp), a mock servlet environment, and the tests' token
 * literal - so its context's key does not change and it keeps sharing one context with every class that uses the same line (Spring
 * reads @SpringBootTest through a meta-annotation as if it sat on the class). It holds no bean and no override: a class that needs one
 * declares it itself, and that class then gets a context of its own.
 */
@Target(ElementType.TYPE)
@Retention(RetentionPolicy.RUNTIME)
@Documented
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
@interface TiffinBoxSpringTest {
}
