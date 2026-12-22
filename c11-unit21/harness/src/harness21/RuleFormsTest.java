package harness21;

import static com.tngtech.archunit.core.domain.JavaClass.Predicates.assignableFrom;
import static com.tngtech.archunit.core.domain.JavaClass.Predicates.assignableTo;
import static com.tngtech.archunit.core.domain.properties.HasName.Predicates.nameMatching;
import static com.tngtech.archunit.core.domain.properties.HasOwner.Predicates.With.owner;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.noClasses;

import com.tiffinbox.CustomerEntityRepository;
import com.tngtech.archunit.base.DescribedPredicate;
import com.tngtech.archunit.core.domain.JavaAccess;
import com.tngtech.archunit.core.domain.JavaCall;
import com.tngtech.archunit.core.domain.JavaClass;
import com.tngtech.archunit.core.domain.JavaClasses;
import com.tngtech.archunit.core.importer.ClassFileImporter;
import com.tngtech.archunit.core.importer.ImportOption;
import com.tngtech.archunit.lang.ArchRule;
import com.tngtech.archunit.lang.syntax.elements.ClassesShould;
import java.util.List;
import java.util.TreeMap;
import java.util.TreeSet;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.junit.jupiter.api.Test;
import org.springframework.context.annotation.Configuration;

/** HARNESS (Course 11, unit 21; a labelled copy only): ArchUnit's own import counts, and each way to write the rule on one import. It asserts nothing. */
class RuleFormsTest {

    private static final Pattern CLASS = Pattern.compile("com\\.tiffinbox\\.web\\.(\\w+)");

    private static void count(String label, JavaClasses classes) {
        var by = new TreeMap<String, Integer>();
        for (JavaClass c : classes) {
            String u = c.getSource().map(s -> s.getUri().toString()).orElse("?");
            by.merge((u.contains("/tiffinbox-core") ? "tiffinbox-core" : "tiffinbox-web") + (u.contains("/test-classes/") ? " tests" : " main"), 1, Integer::sum);
        }
        System.out.println("ARCH21 import " + label + ": " + classes.size() + " classes " + by);
    }

    private static ClassesShould web() {
        return noClasses().that().resideInAPackage("com.tiffinbox.web..").should();
    }

    private static ArchRule access(DescribedPredicate<JavaClass> owner, String names) {
        return web().accessTargetWhere(JavaAccess.Predicates.target(owner(owner)).and(JavaAccess.Predicates.target(nameMatching(names))));
    }

    private static ArchRule call(DescribedPredicate<JavaClass> owner, String names) {
        return web().callMethodWhere(JavaCall.Predicates.target(owner(owner)).and(JavaCall.Predicates.target(nameMatching(names))));
    }

    private static void say(String form, ArchRule rule, JavaClasses classes) {
        try {
            List<String> d = rule.evaluate(classes).getFailureReport().getDetails();
            var blamed = new TreeSet<String>();
            for (String x : d) {
                Matcher m = CLASS.matcher(x);
                if (m.find()) blamed.add(m.group(1));
            }
            System.out.println("ARCH21 form " + form + ": " + (d.isEmpty() ? "GREEN" : "RED, " + d.size() + " lines, blamed " + String.join(" ", blamed)));
        } catch (AssertionError e) {
            System.out.println("ARCH21 form " + form + ": RED, " + e.getMessage().replaceAll("^Rule '.*?' (failed to check any classes)\\..*(?s:.*)$", "$1"));
        }
    }

    @Test
    void everyForm() {
        JavaClasses main = new ClassFileImporter().withImportOption(new ImportOption.DoNotIncludeTests()).importPackages("com.tiffinbox");
        JavaClasses all = new ClassFileImporter().importPackages("com.tiffinbox");
        JavaClasses tests = new ClassFileImporter().withImportOption(new ImportOption.OnlyIncludeTests()).importPackages("com.tiffinbox");
        count("DoNotIncludeTests", main);
        count("no option", all);
        count("OnlyIncludeTests", tests);
        var to = assignableTo(CustomerEntityRepository.class);
        var from = assignableFrom(CustomerEntityRepository.class);
        say("shipped (access, assignableFrom, save|delete|flush)", access(from, "(save|delete|flush).*"), main);
        say("access, assignableTo", access(to, "(save|delete|flush).*"), main);
        say("call, assignableFrom", call(from, "(save|delete|flush).*"), main);
        say("call, assignableTo, save|delete", call(to, "save.*|delete.*"), main);
        say("names save.* only", access(from, "save.*"), main);
        say("depends on the repository", web().dependOnClassesThat(to), main);
        say("depends on it, Pauses left out by name", noClasses().that().resideInAPackage("com.tiffinbox.web..").and().doNotHaveSimpleName("Pauses")
                .should().dependOnClassesThat(to), main);
        say("shipped, tests imported too", access(from, "(save|delete|flush).*"), all);
        say("a harness form without the name filter, the web package misspelt (com.tiffinbox.wep..)", noClasses().that().resideInAPackage("com.tiffinbox.wep..").should()
                .accessTargetWhere(JavaAccess.Predicates.target(owner(from))), main);
        var configurations = new TreeSet<String>();
        for (JavaClass c : tests) if (c.isMetaAnnotatedWith(Configuration.class)) configurations.add(c.getName().substring("com.tiffinbox.web.".length()));
        System.out.println("ARCH21 test configurations in com.tiffinbox (tiffinbox-web): " + configurations.size() + " " + configurations);
    }
}
