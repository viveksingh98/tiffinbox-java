package com.tiffinbox.issuer;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

/** Course 10, unit 27: TiffinBox's own authorization server. Every client and setting is a Spring Boot property (application.yaml). */
@SpringBootApplication
public class IssuerApp {
    public static void main(String[] args) {
        SpringApplication.run(IssuerApp.class, args);
    }
}
