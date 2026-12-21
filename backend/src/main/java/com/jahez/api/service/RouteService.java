package com.jahez.api.service;

import com.jahez.api.model.GeoPoint;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;

/**
 * Builds a believable street-like route between two points without calling a routing API:
 * the path alternates between mostly north-south and mostly east-west legs, with a little
 * deterministic jitter, then gets densified so the driver moves smoothly.
 */
@Service
public class RouteService {

    public List<GeoPoint> route(GeoPoint from, GeoPoint to, long seed) {
        Random rnd = new Random(seed);
        int legs = 6;
        List<GeoPoint> corners = new ArrayList<>();
        corners.add(from);
        double lat = from.lat(), lng = from.lng();
        for (int i = 1; i < legs; i++) {
            double t = (double) i / legs;
            double targetLat = from.lat() + (to.lat() - from.lat()) * t;
            double targetLng = from.lng() + (to.lng() - from.lng()) * t;
            double wobble = 0.0006 * (rnd.nextDouble() - 0.5);
            if (i % 2 == 1) {
                lat = targetLat + wobble;  // move north/south first
            } else {
                lng = targetLng + wobble;  // then east/west
            }
            corners.add(new GeoPoint(lat, lng));
        }
        corners.add(new GeoPoint(to.lat(), lng));
        corners.add(to);
        return densify(corners, 12);
    }

    private static List<GeoPoint> densify(List<GeoPoint> pts, int perLeg) {
        List<GeoPoint> out = new ArrayList<>();
        for (int i = 0; i < pts.size() - 1; i++) {
            GeoPoint a = pts.get(i), b = pts.get(i + 1);
            for (int k = 0; k < perLeg; k++) {
                double t = (double) k / perLeg;
                out.add(new GeoPoint(a.lat() + (b.lat() - a.lat()) * t, a.lng() + (b.lng() - a.lng()) * t));
            }
        }
        out.add(pts.get(pts.size() - 1));
        return out;
    }

    /** Distance in metres (haversine). */
    public static double metres(GeoPoint a, GeoPoint b) {
        double r = 6_371_000;
        double dLat = Math.toRadians(b.lat() - a.lat());
        double dLng = Math.toRadians(b.lng() - a.lng());
        double h = Math.sin(dLat / 2) * Math.sin(dLat / 2)
                + Math.cos(Math.toRadians(a.lat())) * Math.cos(Math.toRadians(b.lat()))
                * Math.sin(dLng / 2) * Math.sin(dLng / 2);
        return 2 * r * Math.asin(Math.sqrt(h));
    }

    public record Position(GeoPoint point, double heading) {}

    /** Point at fraction [0,1] of the route's length, with compass heading in degrees. */
    public static Position along(List<GeoPoint> route, double fraction) {
        double total = 0;
        for (int i = 0; i < route.size() - 1; i++) total += metres(route.get(i), route.get(i + 1));
        double target = Math.max(0, Math.min(1, fraction)) * total;
        for (int i = 0; i < route.size() - 1; i++) {
            GeoPoint a = route.get(i), b = route.get(i + 1);
            double seg = metres(a, b);
            if (target <= seg || i == route.size() - 2) {
                double t = seg == 0 ? 0 : Math.min(1, target / seg);
                GeoPoint p = new GeoPoint(a.lat() + (b.lat() - a.lat()) * t, a.lng() + (b.lng() - a.lng()) * t);
                return new Position(p, heading(a, b));
            }
            target -= seg;
        }
        GeoPoint last = route.get(route.size() - 1);
        return new Position(last, 0);
    }

    static double heading(GeoPoint a, GeoPoint b) {
        double y = Math.sin(Math.toRadians(b.lng() - a.lng())) * Math.cos(Math.toRadians(b.lat()));
        double x = Math.cos(Math.toRadians(a.lat())) * Math.sin(Math.toRadians(b.lat()))
                - Math.sin(Math.toRadians(a.lat())) * Math.cos(Math.toRadians(b.lat()))
                * Math.cos(Math.toRadians(b.lng() - a.lng()));
        return (Math.toDegrees(Math.atan2(y, x)) + 360) % 360;
    }
}
