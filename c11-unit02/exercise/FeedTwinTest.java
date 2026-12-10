package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;

/** Course 11, unit 02 - the exercise: This class splits the cache. Make it reuse FeedTest's context without changing what it tests. */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT,
        properties = "tiffinbox.shutdown-token=not-the-real-tokeN")
class FeedTwinTest {

    @Autowired CustomerFeed feed;

    @Test
    void theTwinSeesTheFeed() {
        assertThat(feed).isNotNull();
    }
}
