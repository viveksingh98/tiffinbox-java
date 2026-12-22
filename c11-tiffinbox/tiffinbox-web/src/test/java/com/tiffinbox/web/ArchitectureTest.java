package com.tiffinbox.web;

import static com.tngtech.archunit.core.domain.JavaAccess.Predicates.target;
import static com.tngtech.archunit.core.domain.JavaClass.Predicates.assignableFrom;
import static com.tngtech.archunit.core.domain.properties.HasName.Predicates.nameMatching;
import static com.tngtech.archunit.core.domain.properties.HasOwner.Predicates.With.owner;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.noClasses;

import com.tiffinbox.CustomerEntityRepository;
import com.tngtech.archunit.core.importer.ImportOption;
import com.tngtech.archunit.junit.AnalyzeClasses;
import com.tngtech.archunit.junit.ArchTest;
import com.tngtech.archunit.lang.ArchRule;

/**
 * Course 11, unit 21: a rule about the code itself. ArchUnit reads TiffinBox's class files - no context starts, no TiffinBox code runs - and the
 * build fails when a web class calls a write method of CustomerEntityRepository. Reading is allowed: Pauses does (findByName).
 *
 * <p>assignableFrom: the repository's own type and the types above it, because customers::save is compiled as CrudRepository.save. It
 * does not see a write that uses no repository method: JDBC, the EntityManager, an entity changed in a transaction (../c11-unit21).
 */
@AnalyzeClasses(packages = "com.tiffinbox", importOptions = ImportOption.DoNotIncludeTests.class)
class ArchitectureTest {

    @ArchTest
    static final ArchRule customersAreWrittenThroughCustomerRepository = noClasses().that().resideInAPackage("com.tiffinbox.web..")
            .should().accessTargetWhere(target(owner(assignableFrom(CustomerEntityRepository.class)))
                    .and(target(nameMatching("(save|delete|flush).*"))))
            .as("no class in com.tiffinbox.web writes through CustomerEntityRepository")
            .because("a write around CustomerRepository skips its @CacheEvict, and the cached list stays old");
}
