package com.tiffinbox;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

/** Course 10, unit 08: the users, by Spring Data JPA (Course 7's repository). Never cached. */
public interface AppUserRepository extends JpaRepository<AppUserEntity, String> {
    List<AppUserEntity> findByPasswordHashIsNull();
}
