package com.jahez.api.model;

/** A saved delivery address of the demo customer. */
public record Address(String id, String labelEn, String labelAr, String detailEn, String detailAr,
                      String city, GeoPoint location) {}
