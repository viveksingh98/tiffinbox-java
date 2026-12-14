package ev17h;

import java.util.Comparator;
import org.junit.jupiter.api.MethodDescriptor;
import org.junit.jupiter.api.MethodOrderer;
import org.junit.jupiter.api.MethodOrdererContext;

/** EV17 harness (scratch only, outside com.tiffinbox): the method order opposite to MethodOrderer.MethodName - for the two-orders runs. */
public class ReverseMethodName implements MethodOrderer {
    @Override
    public void orderMethods(MethodOrdererContext context) {
        context.getMethodDescriptors().sort(Comparator.comparing((MethodDescriptor d) -> d.getMethod().getName()).reversed());
    }
}
