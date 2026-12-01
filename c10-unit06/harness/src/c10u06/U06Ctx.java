package c10u06;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.Callable;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.LinkedBlockingQueue;
import java.util.concurrent.ThreadPoolExecutor;
import java.util.concurrent.TimeUnit;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.task.AsyncTaskExecutor;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.scheduling.annotation.Async;
import org.springframework.scheduling.annotation.EnableAsync;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.task.DelegatingSecurityContextAsyncTaskExecutor;
import org.springframework.stereotype.Component;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * c10-unit06's harness - never TiffinBox's, never in its jar; on the class path by the receipt, named by --spring.main.sources.
 * The S1 probe's ProbeSec (step 8 (a)-(d)) and ProbeAudit's second client, kept to what unit 06 measures. Every hand-off here is the
 * HARNESS's, labelled: @EnableAsync on Boot's applicationTaskExecutor, the decorated executor, the pool of two. Prints facts only
 * (class names, booleans, principals' names) - no thread name, no id.
 */
@Configuration(proxyBeanMethods = false)
@EnableAsync
public class U06Ctx {

    static String who() {
        Authentication a = SecurityContextHolder.getContext().getAuthentication();
        return a == null ? "<none>" : a.getName();
    }

    @Component
    public static class AsyncWho {
        @Async
        public CompletableFuture<String> who() {
            return CompletableFuture.completedFuture(U06Ctx.who() + " virtual=" + Thread.currentThread().isVirtual());
        }
    }

    @RestController
    public static class Probe {
        private final AsyncWho async;
        private final AsyncTaskExecutor decorated;
        private final JdbcTemplate jdbc;
        private volatile ExecutorService pool;
        private final String poolMade;

        Probe(AsyncWho async, AsyncTaskExecutor applicationTaskExecutor, JdbcTemplate jdbc, @Value("${c10.pool-at-start:false}") boolean atStart) {
            this.async = async;
            this.decorated = new DelegatingSecurityContextAsyncTaskExecutor(applicationTaskExecutor);
            this.jdbc = jdbc;
            this.poolMade = atStart ? "at start-up (the control)" : "inside the first caller's request";
            if (atStart) pool = newPool();
        }

        static ExecutorService newPool() {
            ThreadPoolExecutor p = new ThreadPoolExecutor(2, 2, 0, TimeUnit.SECONDS, new LinkedBlockingQueue<>(), Thread.ofPlatform().factory());
            p.prestartAllCoreThreads();
            return p;
        }

        @GetMapping("/probe/ctx")
        Map<String, Object> ctx() throws Exception {
            boolean cp;
            try { Class.forName("io.micrometer.context.ContextSnapshotFactory"); cp = true; } catch (ClassNotFoundException e) { cp = false; }
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("strategy", SecurityContextHolder.getContextHolderStrategy().getClass().getName());
            m.put("virtual", Thread.currentThread().isVirtual());
            m.put("principal", who());
            m.put("async", async.who().get(5, TimeUnit.SECONDS));
            m.put("decorated", decorated.submitCompletable((Callable<String>) U06Ctx::who).get(5, TimeUnit.SECONDS));
            m.put("freshVirtualThread", CompletableFuture.supplyAsync(U06Ctx::who, r -> Thread.ofVirtual().start(r)).get(5, TimeUnit.SECONDS));
            m.put("contextPropagationOnClassPath", cp);
            return m;
        }

        /** a fixed pool of two platform threads - created inside the first caller's request, or at start-up (c10.pool-at-start=true, the control). */
        @GetMapping("/probe/pool")
        Map<String, Object> pool() throws Exception {
            if (pool == null) {
                synchronized (this) {
                    if (pool == null) pool = newPool();
                }
            }
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("pool", poolMade);
            m.put("caller", who());
            m.put("task1", CompletableFuture.supplyAsync(U06Ctx::who, pool).get(5, TimeUnit.SECONDS));
            m.put("task2", CompletableFuture.supplyAsync(U06Ctx::who, pool).get(5, TimeUnit.SECONDS));
            return m;
        }

        /** the second client on H2: the customer rows as JdbcTemplate reads them - names, the by-columns, the stamps' NULL-ness only (no id, no time). */
        @GetMapping("/probe/audit-rows")
        List<String> rows() {
            return jdbc.queryForList("select name || ' ' || meals_per_day || ' ' || coalesce(created_by, 'NULL') || '/' || coalesce(updated_by, 'NULL')"
                + " || ' created_at ' || case when created_at is null then 'NULL' else 'set' end"
                + " || ' updated_at ' || case when updated_at is null then 'NULL' else 'set' end from customer order by id", String.class);
        }
    }
}
