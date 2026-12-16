package ev09h;

import com.github.dockerjava.api.model.ExposedPort;
import com.github.dockerjava.api.model.PortBinding;
import com.github.dockerjava.api.model.Ports;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.redis.test.autoconfigure.DataRedisTest;
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.springframework.context.ApplicationContext;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.test.context.ContextConfiguration;
import org.testcontainers.containers.GenericContainer;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.utility.DockerImageName;
import slice.RedisSlice;

/** Course 11, unit 09 (LABELLED harness): N1NoName with ONE thing changed: asCompatibleSubstituteFor("redis") removed (the image name still starts with redis). */
@DataRedisTest
@ContextConfiguration(classes = RedisSlice.class)
@Testcontainers
class N1NoSubstituteIT {

    @Container
    @ServiceConnection
    static GenericContainer<?> redis = new GenericContainer<>(DockerImageName.parse(Ev09Redis.DIGEST))
            .withImagePullPolicy(name -> false)
            .withExposedPorts(6379)
            .withCreateContainerCmdModifier(cmd -> cmd.getHostConfig().withPortBindings(
                    new PortBinding(Ports.Binding.bindIp("127.0.0.1"), new ExposedPort(6379))));

    @Autowired ApplicationContext ctx;
    @Autowired StringRedisTemplate strings;

    @Test
    void theServiceThatAnswered() {
        Ev09Redis.answer("nosubstitute", ctx, strings, redis);
    }
}
