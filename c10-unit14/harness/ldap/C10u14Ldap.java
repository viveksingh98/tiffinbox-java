import com.unboundid.ldap.listener.InMemoryDirectoryServer;
import com.unboundid.ldap.listener.InMemoryDirectoryServerConfig;
import com.unboundid.ldap.listener.InMemoryListenerConfig;
import com.unboundid.ldap.listener.interceptor.InMemoryInterceptedCompareRequest;
import com.unboundid.ldap.listener.interceptor.InMemoryInterceptedSearchRequest;
import com.unboundid.ldap.listener.interceptor.InMemoryInterceptedSimpleBindResult;
import com.unboundid.ldap.listener.interceptor.InMemoryOperationInterceptor;

/**
 * c10-unit14's LDAP server - the course's harness, never TiffinBox's. UnboundID's in-memory directory (unboundid-ldapsdk 7.0.6, the
 * version Boot manages; the library Boot uses for its embedded directory) run INSIDE the eclipse-temurin:25-jre container by digest:
 * base dc=tiffinbox,dc=local, schema checking off, the entries read from the run's LDIF (a 600 file under secrets/, mounted read-only).
 * Every operation is printed by its KIND: a bind's DN and result code, a search's base, filter and requested attributes, a compare's
 * DN and attribute name - never a password, never a compared value.
 *   java -cp /srv:/srv/unboundid-ldapsdk-7.0.6.jar C10u14Ldap LDIF PORT
 */
public class C10u14Ldap {
    public static void main(String[] a) throws Exception {
        InMemoryDirectoryServerConfig cfg = new InMemoryDirectoryServerConfig("dc=tiffinbox,dc=local");
        cfg.setListenerConfigs(InMemoryListenerConfig.createLDAPConfig("ldap", Integer.parseInt(a[1])));
        cfg.setSchema(null);
        cfg.addInMemoryOperationInterceptor(new InMemoryOperationInterceptor() {
            @Override public void processSimpleBindResult(InMemoryInterceptedSimpleBindResult r) {
                String dn = r.getRequest().getBindDN();
                System.out.println("OP BIND dn=" + (dn == null || dn.isEmpty() ? "<anonymous>" : dn) + " result=" + r.getResult().getResultCode().getName());
            }
            @Override public void processSearchRequest(InMemoryInterceptedSearchRequest r) {
                System.out.println("OP SEARCH base=" + r.getRequest().getBaseDN() + " filter=" + r.getRequest().getFilter() + " attributes="
                        + String.join(",", r.getRequest().getAttributeList()));
            }
            @Override public void processCompareRequest(InMemoryInterceptedCompareRequest r) {
                System.out.println("OP COMPARE dn=" + r.getRequest().getDN() + " attribute=" + r.getRequest().getAttributeName());
            }
        });
        InMemoryDirectoryServer s = new InMemoryDirectoryServer(cfg);
        int n = s.importFromLDIF(true, a[0]);
        s.startListening();
        System.out.println("LDAP listening on " + a[1] + " · entries " + n + " · base dc=tiffinbox,dc=local · groups "
                + s.search("ou=groups,dc=tiffinbox,dc=local", com.unboundid.ldap.sdk.SearchScope.ONE, "(objectClass=groupOfNames)").getEntryCount()
                + " · people " + s.search("ou=people,dc=tiffinbox,dc=local", com.unboundid.ldap.sdk.SearchScope.ONE, "(objectClass=inetOrgPerson)").getEntryCount());
        System.out.flush();
        Thread.currentThread().join();
    }
}
