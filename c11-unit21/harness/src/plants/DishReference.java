package com.tiffinbox.web;

import com.tiffinbox.DishEntity;
import com.tiffinbox.DishEntityRepository;
import java.util.List;

/** PLANT (unit 21, a scratch copy only): a method reference that saves DISHES, not customers - does the rule blame it? No bean, nothing calls it. */
class DishReference {
    private final DishEntityRepository dishes;
    DishReference(DishEntityRepository dishes) { this.dishes = dishes; }
    void addAll(List<DishEntity> all) {
        all.forEach(dishes::save);
    }
}
