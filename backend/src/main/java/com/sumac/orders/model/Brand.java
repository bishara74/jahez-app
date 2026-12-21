package com.sumac.orders.model;

/** A restaurant/food brand in the group. color is a hex string used by the app for theming. */
public record Brand(String id, String nameEn, String nameAr, String taglineEn, String taglineAr,
                    String color, String emoji) {}
