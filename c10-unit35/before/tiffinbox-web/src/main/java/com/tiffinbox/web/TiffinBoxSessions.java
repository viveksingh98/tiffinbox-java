package com.tiffinbox.web;

import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.ExampleObject;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import java.net.URI;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.session.FindByIndexNameSessionRepository;
import org.springframework.session.Session;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Course 10, unit 19: logout everywhere - every session Spring Session's indexed repository holds
 * under the signed-in user's name is deleted, on every JVM that shares the store. A POST, so CSRF stays on. On a run without an indexed
 * store (the default run: Tomcat's sessions; the redis-session profile without repository-type indexed) there is nothing to find by name:
 * 409, a problem detail of TiffinBox's own type (Course 9's house style for TiffinBox's own refusals, R.583), pinned by SessionsEndAllTest.
 */
@RestController
class TiffinBoxSessions {

    /** The refusal's problem type - the scheme of TiffinBoxErrors' types. */
    static final URI SESSION_STORE_NOT_INDEXED = URI.create("tag:tiffinbox.example,2026:session-store-not-indexed");

    private final ObjectProvider<FindByIndexNameSessionRepository<? extends Session>> sessions;

    TiffinBoxSessions(ObjectProvider<FindByIndexNameSessionRepository<? extends Session>> sessions) {
        this.sessions = sessions;
    }

    @ApiResponse(responseCode = "200", description = "Every session of the signed-in user ended, counted",
            content = @Content(mediaType = "text/plain", examples = @ExampleObject(name = "ended", value = "ended 2\n")))
    @ApiResponse(responseCode = "409", description = "No session store indexed by name on this run", content = @Content(mediaType = "application/problem+json",
            schema = @Schema(implementation = ProblemDetail.class), examples = @ExampleObject(name = "session-store-not-indexed", value = "{\"detail\":\"no session store indexed by principal name on this run\",\"instance\":\"/account/sessions/end-all\",\"status\":409,\"title\":\"No indexed session store\",\"type\":\"tag:tiffinbox.example,2026:session-store-not-indexed\"}")))
    @PostMapping("/account/sessions/end-all")
    ResponseEntity<?> endAll(Authentication who) {
        var repo = sessions.getIfAvailable();
        if (repo == null) {
            ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.CONFLICT, "no session store indexed by principal name on this run");
            problem.setType(SESSION_STORE_NOT_INDEXED);
            problem.setTitle("No indexed session store");
            return ResponseEntity.status(HttpStatus.CONFLICT).contentType(MediaType.APPLICATION_PROBLEM_JSON).body(problem);
        }
        var ids = repo.findByPrincipalName(who.getName()).keySet();
        ids.forEach(repo::deleteById);
        return ResponseEntity.ok().contentType(MediaType.TEXT_PLAIN).body("ended " + ids.size() + "\n");
    }
}
