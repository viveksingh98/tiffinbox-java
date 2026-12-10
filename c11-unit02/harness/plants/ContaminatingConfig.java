package com.tiffinbox.web;
/** PLANT (Course 11 unit 02, S11.21): a harness @Configuration INSIDE com.tiffinbox - TiffinBoxApp's @ComponentScan pulls it into every full context,
 *  so the twin's bean count moves off the census and the bean check must FAIL. Never in the anchor. */
@org.springframework.context.annotation.Configuration(proxyBeanMethods = false)
class ContaminatingConfig {
    @org.springframework.context.annotation.Bean String contaminatingBean() { return "contaminated"; }
}
