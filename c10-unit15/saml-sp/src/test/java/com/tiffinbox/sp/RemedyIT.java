package com.tiffinbox.sp;

import static com.tiffinbox.sp.Saml15.*;
import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.test.annotation.DirtiesContext;

/** The remedy (sp.require-in-response-to=true): an unsolicited response and its replay are refused; the SP-initiated walk still signs in. */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.DEFINED_PORT,
        properties = {"sp.require-in-response-to=true", "logging.level.org.springframework.security.authentication.ProviderManager=DEBUG"})
@DirtiesContext
@ExtendWith(OutputCaptureExtension.class)
class RemedyIT {

    @Test
    void remedyRefusesTheUnsolicitedResponseAndItsReplayBesideTheWalk(CapturedOutput out) {
        Response rt = unsolicited("tiffinbox");
        Outcome first = post(new Session(), rt);
        String why = reason(out.getOut());
        Outcome replay = post(new Session(), rt);
        Session s = new Session();
        Outcome walk = post(s, answer(spStart(s)));
        cap("remedy · unsolicited response: " + first.line() + " · SP log: " + why);
        cap("remedy · the same response again (replay): " + replay.line());
        cap("remedy · CONTROL the SP-initiated walk: " + walk.line());
        assertThat(first.signedIn()).isFalse();
        assertThat(why).contains("unsolicited response refused: no InResponseTo");
        assertThat(replay.signedIn()).isFalse();
        assertThat(walk.signedIn()).isTrue();
    }
}
