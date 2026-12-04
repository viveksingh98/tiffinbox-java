package com.tiffinbox;

import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

/** Course 10, unit 08: the users, by Spring Data JPA (Course 7's repository). Never cached. */
public interface AppUserRepository extends JpaRepository<AppUserEntity, String> {
    List<AppUserEntity> findByPasswordHashIsNull();

    /** Course 10, unit 22: the row for a provider's user name, case ignored (Keycloak hands back 'asha' for the row 'Asha'). Two rows that
     *  differ only by case would be an error here, never a guess. */
    Optional<AppUserEntity> findByUsernameIgnoreCase(String username);
}
