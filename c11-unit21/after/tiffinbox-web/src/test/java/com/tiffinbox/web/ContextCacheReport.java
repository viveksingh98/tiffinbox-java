package com.tiffinbox.web;

import java.util.Collections;
import java.util.Set;
import java.util.WeakHashMap;

import org.springframework.context.ApplicationContext;
import org.springframework.test.context.TestContext;
import org.springframework.test.context.TestExecutionListener;
import org.springframework.test.context.cache.ContextCache;
import org.springframework.test.context.cache.DefaultCacheAwareContextLoaderDelegate;

/**
 * Course 11, unit 02: the suite prints its own context count. The number it calls "loaded" is its OWN count of application
 * contexts it saw running (each new context object counted once, when a test instance is prepared against it) - never the
 * cache's miss count, because a lookup that fails to load a context (or is skipped by the failure threshold) is a miss too.
 * Lookups that loaded nothing (misses minus contexts seen) are printed apart. One line after each test class that changed either
 * number. Registered in src/test/resources/META-INF/spring.factories, so no test class names it and no context's key changes
 * (listeners are not part of the key). The cache is Spring's own, reached through the delegate's protected getter - the default
 * delegate shares one static cache per JVM.
 */
public class ContextCacheReport implements TestExecutionListener {

    private static final Set<ApplicationContext> SEEN = Collections.newSetFromMap(new WeakHashMap<>());
    private static int loaded;
    private static int lastLoaded;
    private static int lastMisses;

    private static final class Delegate extends DefaultCacheAwareContextLoaderDelegate {
        ContextCache cache() {
            return getContextCache();
        }
    }

    private static final Delegate DELEGATE = new Delegate();

    @Override
    public void prepareTestInstance(TestContext testContext) {
        see(testContext);
    }

    @Override
    public void beforeTestMethod(TestContext testContext) {
        see(testContext);
    }

    private static void see(TestContext testContext) {
        if (testContext.hasApplicationContext() && SEEN.add(testContext.getApplicationContext())) {
            loaded++;
        }
    }

    @Override
    public void afterTestClass(TestContext testContext) {
        ContextCache cache = DELEGATE.cache();
        int misses = cache.getMissCount();
        if (loaded == lastLoaded && misses == lastMisses) {
            return;
        }
        String last = testContext.getTestClass().getSimpleName();
        int nothing = misses - loaded;
        if (loaded != lastLoaded) {
            System.out.println("context cache: " + loaded + " contexts loaded in this test JVM, " + cache.size() + " held, last by " + last
                    + (nothing > 0 ? "; " + nothing + " lookups loaded nothing" : ""));
        }
        else {
            System.out.println("context cache: " + last + " loaded no context (" + nothing + " lookups loaded nothing); still " + loaded
                    + " contexts loaded in this test JVM, " + cache.size() + " held");
        }
        lastLoaded = loaded;
        lastMisses = misses;
    }
}
