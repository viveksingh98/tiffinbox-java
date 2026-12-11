package probe01;

import java.net.DatagramSocket;
import java.net.InetSocketAddress;
import org.junit.jupiter.api.Test;
import org.springframework.context.annotation.Configuration;
import org.springframework.test.context.junit.jupiter.SpringJUnitConfig;

/** PLANT (Course 11 unit 01): ONE outbound socket the sampler must catch - a UDP socket connected to 192.0.2.1 (TEST-NET-1, RFC 5737),
 *  left open so the after-method sample sees it. Connecting a UDP socket sends no packet: the socket table gets a remote end, the network nothing. */
@SpringJUnitConfig(PlantOutboundTest.Empty.class)
class PlantOutboundTest {
    @Configuration static class Empty { }
    static DatagramSocket open;
    @Test void opensOneOutboundSocket() throws Exception {
        open = new DatagramSocket();
        open.connect(new InetSocketAddress("192.0.2.1", 22109));
    }
}
