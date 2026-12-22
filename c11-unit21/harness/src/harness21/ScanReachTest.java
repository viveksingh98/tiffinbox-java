package harness21;

import static com.tngtech.archunit.base.DescribedPredicate.not;
import static com.tngtech.archunit.core.domain.properties.HasName.Predicates.nameMatching;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.noClasses;

import com.tngtech.archunit.core.importer.ImportOption;
import com.tngtech.archunit.junit.AnalyzeClasses;
import com.tngtech.archunit.junit.ArchTest;
import com.tngtech.archunit.lang.ArchRule;
import org.springframework.context.annotation.Configuration;

/** HARNESS (Course 11, unit 21; never in the application's own tests): S11.39 as a second ArchUnit rule. It must read the TEST classes, the opposite import option of ArchitectureTest. */
@AnalyzeClasses(packages = "com.tiffinbox", importOptions = ImportOption.OnlyIncludeTests.class)
class ScanReachTest {

    @ArchTest
    static final ArchRule noTestConfigurationWhereTheApplicationScans = noClasses().that().resideInAPackage("com.tiffinbox..")
            .and(not(nameMatching("com\\.tiffinbox\\.web\\.(ResourceServer|OAuth2|Opaque)ProfileYamlTest\\$Bind")))
            .should().beMetaAnnotatedWith(Configuration.class)
            .as("no test configuration in com.tiffinbox beyond the three Bind classes")
            .because("TiffinBoxApp scans com.tiffinbox, test classes included");
}
