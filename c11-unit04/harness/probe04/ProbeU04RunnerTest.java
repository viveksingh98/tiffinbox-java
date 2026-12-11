package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.runner.ApplicationContextRunner;
import org.springframework.data.redis.cache.RedisCacheConfiguration;
import org.springframework.data.redis.connection.RedisConnectionFactory;

/** HARNESS (Course 11 unit 04, LABELLED): ApplicationContextRunner on RedisCaching (@ConditionalOnProperty spring.cache.type=redis) - no Spring Boot test context. */
class ProbeU04RunnerTest {
	ApplicationContextRunner runner = new ApplicationContextRunner()
			.withUserConfiguration(RedisCaching.class)
			.withBean(RedisConnectionFactory.class, () -> org.mockito.Mockito.mock(RedisConnectionFactory.class))
			.withBean(org.springframework.boot.cache.autoconfigure.CacheProperties.class);
	@Test void off() { runner.run(c -> { System.out.println("U04 RUNNER without the property: RedisCacheConfiguration beans=" + c.getBeanNamesForType(RedisCacheConfiguration.class).length + " · beans in the runner's context=" + c.getBeanDefinitionNames().length); assertThat(c).doesNotHaveBean(RedisCacheConfiguration.class); }); }
	@Test void on() { runner.withPropertyValues("spring.cache.type=redis").run(c -> { System.out.println("U04 RUNNER spring.cache.type=redis: RedisCacheConfiguration beans=" + c.getBeanNamesForType(RedisCacheConfiguration.class).length + " · beans in the runner's context=" + c.getBeanDefinitionNames().length); assertThat(c).hasSingleBean(RedisCacheConfiguration.class); }); }
}
