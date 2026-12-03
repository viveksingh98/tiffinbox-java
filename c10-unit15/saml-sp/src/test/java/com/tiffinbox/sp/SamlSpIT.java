package com.tiffinbox.sp;

import static com.tiffinbox.sp.Saml15.*;
import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.MethodOrderer;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestMethodOrder;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.test.annotation.DirtiesContext;

/**
 * The service provider's SAML checks against the local identity provider (Keycloak on 127.0.0.1:21545, started by ../harness).
 * Every response here is Keycloak's own, signed by Keycloak — nothing is re-signed or forged; a wrong Audience comes from Keycloak's
 * second SAML client ("another SP"). Each test puts the case beside its control.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.DEFINED_PORT,
        properties = "logging.level.org.springframework.security.authentication.ProviderManager=DEBUG")
@DirtiesContext
@ExtendWith(OutputCaptureExtension.class)
@TestMethodOrder(MethodOrderer.MethodName.class)
class SamlSpIT {

    /** The walk: Asha signs in at the IdP; the SP sees a signed statement, never her password. Also the SP's metadata. */
    @Test
    void a_walkSignsAshaInWithTheSamlFactor() {
        Session sp = new Session();
        Resp md = sp.get(SP + "/saml2/service-provider-metadata/keycloak");
        cap("walk · metadata GET -> " + md.status() + " · entityID " + find("entityID=\"([^\"]+)\"", md.body())
                + " · signing keys " + count("<(?:\\w+:)?KeyDescriptor use=\"signing\"", md.body())
                + " · ACS binding " + find("AssertionConsumerService[^>]*Binding=\"[^\"]*:([^\":]+)\"", md.body()));
        Request req = spStart(sp);
        cap("walk · AuthnRequest to " + req.action() + " · signatures " + count("<(?:\\w+:)?Signature[ >]", req.xml())
                + " · algorithm " + find("SignatureMethod Algorithm=\"[^\"]*#([^\"]+)\"", req.xml())
                + " · SignatureValue base64 chars " + find("<(?:\\w+:)?SignatureValue>([^<]+)<", req.xml()).replaceAll("&#13;|\\s", "").length()
                + " · ACS " + find("AssertionConsumerServiceURL=\"([^\"]+)\"", req.xml()));
        Session kc = new Session();
        Resp login = idpReceive(kc, req.action(), req.samlRequest(), req.relayState());
        String formAction = find("<form[^>]*id=\"kc-form-login\"[^>]*action=\"(https?://[^/]+)", login.body());
        cap("walk · the IdP's page: " + login.status() + " · title " + find("<title>([^<]+)</title>", login.body())
                + " · the password form posts to " + formAction);
        Response r = idpSignIn(kc, login);
        cap("walk · response " + shape(r, req));
        Outcome o = post(sp, r);
        cap("walk · " + o.line());
        assertThat(md.status()).isEqualTo(200);
        assertThat(count("<(?:\\w+:)?Signature[ >]", req.xml())).isEqualTo(1);
        assertThat(formAction).isEqualTo(KC);
        assertThat(count("<(?:\\w+:)?Signature[ >]", r.xml())).isEqualTo(2);
        assertThat(r.inResponseTo()).isEqualTo(req.id());
        assertThat(o.signedIn()).isTrue();
        assertThat(o.who()).contains("authentication=Saml2AssertionAuthentication", "FACTOR_SAML_RESPONSE", "ROLE_USER",
                "attributes=email", "sessionIndexes=1");
    }

    /** InResponseTo: a response to ANOTHER request (session A's) posted with session B → refused; the same bytes in session A → in. */
    @Test
    void b_responseToAnotherRequestIsRefusedBesideItsOwnSession(CapturedOutput out) {
        Session a = new Session(), b = new Session();
        Request reqA = spStart(a);
        Response ra = answer(reqA);
        Request reqB = spStart(b);
        cap("in-response-to · response " + shape(ra, reqA, reqB));
        Outcome refused = post(b, ra);
        String why = reason(out.getOut());
        Outcome control = post(a, ra);
        cap("in-response-to · posted with session B (saved request B): " + refused.line() + " · SP log: " + why);
        cap("in-response-to · CONTROL the same bytes with session A: " + control.line());
        assertThat(refused.signedIn()).isFalse();
        assertThat(refused.acsPath()).isEqualTo("/login?error");
        assertThat(why).contains("does not match the ID of the authentication request");
        assertThat(control.signedIn()).isTrue();
    }

    /** A solicited response posted in a session that saved no request → refused; the same bytes in its own session → in. */
    @Test
    void c_responseWithNoSavedRequestIsRefusedBesideItsOwnSession(CapturedOutput out) {
        Session a = new Session(), fresh = new Session();
        Response ra = answer(spStart(a));
        Outcome refused = post(fresh, ra);
        String why = reason(out.getOut());
        Outcome control = post(a, ra);
        cap("no-saved-request · posted with a new session: " + refused.line() + " · SP log: " + why);
        cap("no-saved-request · CONTROL the same bytes with its own session: " + control.line());
        assertThat(refused.signedIn()).isFalse();
        assertThat(why).contains("no saved authentication request was found");
        assertThat(control.signedIn()).isTrue();
    }

    /** Audience: Keycloak's response for ANOTHER service provider → refused; its response for this SP → in. */
    @Test
    void d_responseForAnotherServiceProviderIsRefusedBesideOneForThisSp(CapturedOutput out) {
        Response other = unsolicited("another");
        cap("audience · response " + shape(other));
        Outcome refused = post(new Session(), other);
        String why = reason(out.getOut());
        Response mine = unsolicited("tiffinbox");
        Outcome control = post(new Session(), mine);
        cap("audience · another SP's response: " + refused.line() + " · SP log: " + why);
        cap("audience · CONTROL this SP's response: " + control.line());
        assertThat(other.xml()).contains("urn:c10u15:another-sp");
        assertThat(refused.signedIn()).isFalse();
        assertThat(why).contains("None of the audiences");
        assertThat(control.signedIn()).isTrue();
    }

    /** Tamper: NameID changed asha → ravi inside the signed assertion → refused; the untouched response of a second walk → in. */
    @Test
    void e_tamperedAssertionIsRefusedBesideAnUntouchedOne(CapturedOutput out) {
        Session s1 = new Session();
        Response r1 = answer(spStart(s1));
        String changed = r1.xml().replaceFirst("(<(?:\\w+:)?NameID[^>]*>)asha<", "$1ravi<");
        Outcome refused = post(s1, r1.withXml(changed));
        String why = reason(out.getOut());
        Session s2 = new Session();
        Outcome control = post(s2, answer(spStart(s2)));
        cap("tamper · NameID asha -> ravi in the signed assertion (changed: " + !changed.equals(r1.xml()) + "): " + refused.line() + " · SP log: " + why);
        cap("tamper · CONTROL an untouched response (a second walk): " + control.line());
        assertThat(changed).isNotEqualTo(r1.xml());
        assertThat(refused.signedIn()).isFalse();
        assertThat(why).contains("Invalid signature for object");
        assertThat(control.signedIn()).isTrue();
    }

    /** The hazard, as measured: an unsolicited response (no InResponseTo) is accepted — and the same bytes again in a new session. */
    @Test
    void f_unsolicitedResponseIsAcceptedAndAcceptedAgain() {
        Response rt = unsolicited("tiffinbox");
        cap("unsolicited · response " + shape(rt));
        Outcome first = post(new Session(), rt);
        Outcome replay = post(new Session(), rt);
        cap("unsolicited · first post, a new session: " + first.line());
        cap("unsolicited · the same response again, another new session (replay): " + replay.line());
        assertThat(rt.inResponseTo()).isNull();
        assertThat(first.signedIn()).isTrue();
        assertThat(replay.signedIn()).isTrue();
    }

    /** The provider does not require an AuthnStatement: switched off at the IdP → still signed in, 0 session indexes; on → 1. */
    @Test
    void g_responseWithoutAuthnStatementIsAcceptedBesideOneWithIt() {
        int off = setClientAttribute(SP_ENTITY, "saml.authnstatement", "false");
        Outcome without;
        String shapeOff;
        try {
            Session s = new Session();
            Request q = spStart(s);
            Response r = answer(q);
            shapeOff = shape(r, q);
            without = post(s, r);
        } finally {
            cap("no-authn · client attribute saml.authnstatement=false: PUT -> " + off + " · restored true: PUT -> "
                    + setClientAttribute(SP_ENTITY, "saml.authnstatement", "true"));
        }
        Session s = new Session();
        Outcome with = post(s, answer(spStart(s)));
        cap("no-authn · response " + shapeOff);
        cap("no-authn · without AuthnStatement: " + without.line());
        cap("no-authn · CONTROL with AuthnStatement: " + with.line());
        assertThat(shapeOff).contains("AuthnStatement false");
        assertThat(without.signedIn()).isTrue();
        assertThat(without.who()).contains("sessionIndexes=0");
        assertThat(with.who()).contains("sessionIndexes=1");
    }

    /** The IdP requires a signed AuthnRequest: the signature stripped → its error page "Invalid requester"; signed → its sign-in form. */
    @Test
    void h_unsignedRequestIsRefusedByTheIdpBesideTheSignedOne() {
        Request req = spStart(new Session());
        String stripped = req.xml().replaceAll("(?s)<(\\w+:)?Signature[ >].*?</(\\w+:)?Signature>", "");
        Resp refused = idpReceive(new Session(), req.action(), b64(stripped), req.relayState());
        Resp control = idpReceive(new Session(), req.action(), req.samlRequest(), req.relayState());
        cap("unsigned-request · signature stripped (signatures left " + count("<(?:\\w+:)?Signature[ >]", stripped) + "): IdP -> " + refused.status()
                + " · \"Invalid requester\" " + refused.body().contains("Invalid requester") + " · sign-in form " + refused.body().contains("kc-form-login"));
        cap("unsigned-request · CONTROL the signed request: IdP -> " + control.status() + " · sign-in form " + control.body().contains("kc-form-login"));
        assertThat(refused.status()).isEqualTo(400);
        assertThat(refused.body()).contains("Invalid requester").doesNotContain("kc-form-login");
        assertThat(control.body()).contains("kc-form-login");
    }
}
