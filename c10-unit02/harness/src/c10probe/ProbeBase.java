package c10probe;

import jakarta.servlet.DispatcherType;
import jakarta.servlet.MultipartConfigElement;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.web.servlet.AbstractFilterRegistrationBean;
import org.springframework.boot.web.servlet.ServletContextInitializerBeans;
import org.springframework.context.ApplicationContext;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.method.HandlerMethod;
import org.springframework.web.servlet.HandlerInterceptor;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

/** C10 S1 probe harness (harness class path only): the handler-ran witness, the servlet filters in order, the multipart limits. */
@Configuration(proxyBeanMethods = false)
public class ProbeBase implements WebMvcConfigurer {

    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        registry.addInterceptor(new HandlerInterceptor() {
            @Override
            public boolean preHandle(HttpServletRequest req, HttpServletResponse res, Object handler) {
                String h = handler instanceof HandlerMethod hm ? hm.getBeanType().getSimpleName() + "." + hm.getMethod().getName() : handler.getClass().getSimpleName();
                System.out.println("PROBE handler-ran " + h + " dispatch=" + req.getDispatcherType() + " " + req.getMethod() + " " + req.getRequestURI());
                return true;
            }
        });
    }

    @Bean
    ApplicationRunner probeFilters(ApplicationContext ctx) {
        return args -> {
            ServletContextInitializerBeans beans = new ServletContextInitializerBeans((org.springframework.beans.factory.ListableBeanFactory) ctx.getAutowireCapableBeanFactory());
            beans.forEach(i -> {
                if (i instanceof AbstractFilterRegistrationBean<?> f) {
                    System.out.println("PROBE filter order=" + f.getOrder() + " name=" + f.getFilterName() + " class=" + f.getClass().getSimpleName()
                        + " urls=" + f.getUrlPatterns() + " dispatchers=" + dispatchers(f));
                }
            });
            ctx.getBeanProvider(MultipartConfigElement.class).ifAvailable(m -> System.out.println("PROBE multipart maxFileSize=" + m.getMaxFileSize()
                + " maxRequestSize=" + m.getMaxRequestSize() + " fileSizeThreshold=" + m.getFileSizeThreshold()));
        };
    }

    private static String dispatchers(AbstractFilterRegistrationBean<?> f) {
        try {
            var m = AbstractFilterRegistrationBean.class.getDeclaredMethod("determineDispatcherTypes");
            m.setAccessible(true);
            return String.valueOf(m.invoke(f));
        } catch (ReflectiveOperationException e) {
            return "?";
        }
    }
}
