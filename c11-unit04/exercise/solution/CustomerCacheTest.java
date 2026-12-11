package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import com.tiffinbox.CustomerRepository;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.cache.CacheManager;
import org.springframework.cache.interceptor.SimpleKey;
import org.springframework.test.context.bean.override.mockito.MockitoSpyBean;

/** Course 11, unit 04 - the exercise: this test mocks the repository and asserts the cache. Fix it without removing the assertion. */
@TiffinBoxSpringTest
class CustomerCacheTest {

    @MockitoSpyBean
    CustomerRepository repo;

    @Autowired
    CacheManager caches;

    @Test
    void secondCallComesFromTheCache() throws Exception {
        caches.getCache("customers").clear();
        repo.findAll();
        repo.findAll();
        boolean cached = caches.getCache("customers").get(SimpleKey.EMPTY) != null;
        System.out.println("EXERCISE cacheEntryAfterTwoCalls=" + cached);
        assertThat(cached).isTrue();
    }
}
