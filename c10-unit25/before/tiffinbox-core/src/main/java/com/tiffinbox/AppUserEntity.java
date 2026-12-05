package com.tiffinbox;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/** Course 10, unit 08: one row of app_user (V8). */
@Entity
@Table(name = "app_user")
public class AppUserEntity {

    @Id
    @Column(length = 60)
    private String username;

    @Column(name = "password_hash", length = 100)
    private String passwordHash;

    @Column(nullable = false)
    private boolean enabled = true;

    @Column(nullable = false, length = 20)
    private String authority;

    @Column(name = "customer_id")
    private Long customerId;

    protected AppUserEntity() { }

    public String getUsername() { return username; }
    public String getPasswordHash() { return passwordHash; }
    public void setPasswordHash(String h) { this.passwordHash = h; }
    public boolean isEnabled() { return enabled; }
    public String getAuthority() { return authority; }
    public Long getCustomerId() { return customerId; }
}
