package com.jahez.api.model;

import java.math.BigDecimal;
import java.util.List;

public record MenuItem(String id, String brandId, String category,
                       String nameEn, String nameAr, String descriptionEn, String descriptionAr,
                       BigDecimal price, String emoji, int calories, boolean popular, List<String> tags,
                       boolean soldOut) {

    public MenuItem(String id, String brandId, String category, String nameEn, String nameAr, String descriptionEn,
                    String descriptionAr, BigDecimal price, String emoji, int calories, boolean popular,
                    List<String> tags) {
        this(id, brandId, category, nameEn, nameAr, descriptionEn, descriptionAr, price, emoji, calories, popular, tags,
                false);
    }

    public MenuItem withSoldOut(boolean value) {
        return new MenuItem(id, brandId, category, nameEn, nameAr, descriptionEn, descriptionAr, price, emoji, calories,
                popular, tags, value);
    }
}
