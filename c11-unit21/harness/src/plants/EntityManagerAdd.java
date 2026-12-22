package com.tiffinbox.web;

import com.tiffinbox.CustomerEntity;
import com.tiffinbox.MealType;
import jakarta.persistence.EntityManager;

/** PLANT (unit 21, a scratch copy only): a write that uses neither repository, by the EntityManager. No bean, nothing calls it. */
class EntityManagerAdd {
    private final EntityManager em;
    EntityManagerAdd(EntityManager em) { this.em = em; }
    void add(String name) {
        em.persist(new CustomerEntity(name, 1, 100, MealType.VEG));
    }
}
