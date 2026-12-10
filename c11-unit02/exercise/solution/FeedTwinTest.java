package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;

/** Course 11, unit 02 - the exercise: the solution: the same properties as FeedTest, character for character. */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT,
        properties = "tiffinbox.shutdown-token=not-the-real-token")
class FeedTwinTest {

    @Autowired CustomerFeed feed;

    @Test
    void theTwinSeesTheFeed() {
        assertThat(feed).isNotNull();
    }
}
