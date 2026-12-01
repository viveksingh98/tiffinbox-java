package c10u06ex;

import java.util.LinkedHashMap;
import java.util.Map;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.TimeUnit;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.task.AsyncTaskExecutor;
import org.springframework.core.task.SimpleAsyncTaskExecutor;
import org.springframework.scheduling.annotation.Async;
import org.springframework.scheduling.annotation.EnableAsync;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.task.DelegatingSecurityContextAsyncTaskExecutor;
import org.springframework.stereotype.Component;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/** c10-unit06's exercise - the refused wrong solution: the broken file unchanged, run with refused/jvm.flags: an @Async task on its own executor asks who it is working for. */
@Configuration(proxyBeanMethods = false)
@EnableAsync
public class ExerciseAsync {

    static String who() {
        Authentication a = SecurityContextHolder.getContext().getAuthentication();
        return a == null ? "<none>" : a.getName();
    }

    @Bean
    AsyncTaskExecutor exerciseExecutor() {
        SimpleAsyncTaskExecutor e = new SimpleAsyncTaskExecutor("exercise-");
        e.setVirtualThreads(true);
        return e; // the task runs on a new virtual thread: what does it see?
    }

    @Component
    public static class Task {
        @Async("exerciseExecutor")
        public CompletableFuture<String> who() {
            return CompletableFuture.completedFuture(ExerciseAsync.who());
        }
    }

    @RestController
    public static class Who {
        private final Task task;

        Who(Task task) {
            this.task = task;
        }

        @GetMapping("/exercise/who")
        Map<String, Object> who() throws Exception {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("strategy", SecurityContextHolder.getContextHolderStrategy().getClass().getName());
            m.put("request", ExerciseAsync.who());
            m.put("task", task.who().get(5, TimeUnit.SECONDS));
            return m;
        }
    }
}
