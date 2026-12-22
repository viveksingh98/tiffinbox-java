package com.tiffinbox.web;

import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.noClasses;

import com.tiffinbox.CustomerEntityRepository;
import com.tngtech.archunit.core.importer.ImportOption;
import com.tngtech.archunit.junit.AnalyzeClasses;
import com.tngtech.archunit.junit.ArchTest;
import com.tngtech.archunit.lang.ArchRule;

/** Course 11, unit 21, the exercise: red on Pauses, which only reads through the entity repository. */
@AnalyzeClasses(packages = "com.tiffinbox", importOptions = ImportOption.DoNotIncludeTests.class)
class ArchitectureTest {

    @ArchTest
    static final ArchRule customersAreWrittenThroughCustomerRepository = noClasses().that().resideInAPackage("com.tiffinbox.web..").and().doNotHaveSimpleName("Pauses")
            .should().dependOnClassesThat().areAssignableTo(CustomerEntityRepository.class)
            .because("a write around CustomerRepository skips its @CacheEvict, and the cached list stays old");
}
