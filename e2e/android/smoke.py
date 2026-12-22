"""Installs Jahez on a running Android emulator and uses it like a person would.

    python3 smoke.py jahez.apk jahez-local.apk

jahez.apk is the build people download; it only has to start. jahez-local.apk is the same app pointed at
http://localhost:8080, where this script starts the API (backend/target must hold the jar). Flutter describes
the screen to Android's accessibility service, and that description is what this reads. Screenshots go to out/.
"""

import json
import os
import re
import subprocess
import sys
import time
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE / "out"
JAR = HERE.parent.parent / "backend/target/jahez-api-0.1.0.jar"
APP = "com.jahez.jahez_app"
API = "http://localhost:8080/api"


def adb(*args, check=True):
    return subprocess.run(["adb", *args], check=check, capture_output=True, text=True, timeout=180).stdout


def screen():
    """What is on screen: (label, (left, top, right, bottom)) for each thing that has a label."""
    adb("shell", "rm", "-f", "/sdcard/ui.xml")
    adb("shell", "uiautomator", "dump", "/sdcard/ui.xml", check=False)
    xml = adb("exec-out", "cat", "/sdcard/ui.xml", check=False)
    try:
        root = ET.fromstring(xml)
    except ET.ParseError:
        return []  # the screen was still moving
    found = []
    for n in root.iter("node"):
        label = " ".join(filter(None, (n.get("text"), n.get("content-desc"), n.get("hint"))))
        box = tuple(map(int, re.findall(r"-?\d+", n.get("bounds"))))
        if label and box[2] > box[0] and box[3] > box[1]:
            found.append((label, box))
    return found


def look(pattern):
    return next((box for label, box in screen() if re.search(pattern, label)), None)


def wait(pattern, seconds=45, scroll=False):
    end = time.time() + seconds
    while time.time() < end:
        box = look(pattern)
        if box:
            return box
        slow = look("^Wait$")  # "Pixel Launcher isn't responding": the emulator itself is still settling
        if slow:
            adb("shell", "input", "tap", str((slow[0] + slow[2]) // 2), str((slow[1] + slow[3]) // 2))
        elif scroll:
            adb("shell", "input", "swipe", "540", "1600", "540", "900", "300")
        time.sleep(0.5)
    raise AssertionError(f"never saw {pattern!r}; on screen: {[label for label, _ in screen()]}")


def tap(pattern, **options):
    wait(pattern, **options)
    time.sleep(0.6)  # let a page or list that is still sliding settle, then look again
    left, top, right, bottom = wait(pattern, **options)
    adb("shell", "input", "tap", str((left + right) // 2), str((top + bottom) // 2))


def shot(name):
    with open(OUT / f"{name}.png", "wb") as f:
        subprocess.run(["adb", "exec-out", "screencap", "-p"], stdout=f, check=True, timeout=60)


def start():
    adb("shell", "am", "start", "-W", "-n", f"{APP}/.MainActivity")


def call(path, body=None, token=None):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    data = None if body is None else json.dumps(body).encode()
    with urllib.request.urlopen(urllib.request.Request(API + path, data, headers), timeout=20) as r:
        return json.load(r)


def start_api():
    blank = ("DATABASE_URL", "OPENROUTER_API_KEY", "RESEND_API_KEY", "GOOGLE_CLIENT_ID", "SENTRY_DSN")
    env = {**os.environ, **dict.fromkeys(blank, ""), "PAYMENTS_PROVIDER": "test", "JWT_SECRET": "e2e", "PORT": "8080"}
    speed = ["--jahez.orders.step-seconds=4", "--jahez.delivery.drive-seconds=40", "--jahez.delivery.driver-wait-seconds=30"]
    with open(OUT / "api.log", "w") as log:
        server = subprocess.Popen(["java", "-jar", str(JAR), *speed], env=env, stdout=log, stderr=log)
    for _ in range(90):
        try:
            call("/health")
            return server
        except OSError:
            time.sleep(1)
    server.kill()
    raise AssertionError("the API did not start")


def released_app_starts(apk):
    adb("install", "-r", apk)
    adb("shell", "am", "start", "-W", "-a", "android.settings.APPLICATION_DETAILS_SETTINGS", "-d", "package:" + APP)  # TEMP
    time.sleep(3)  # TEMP
    shot("0-icon")  # TEMP
    adb("shell", "am", "start", "-n", f"{APP}/.MainActivity")  # TEMP
    time.sleep(0.3)  # TEMP
    shot("0-splash")  # TEMP
    start()
    wait("Try it as a guest", seconds=90)
    shot("1-welcome")
    adb("uninstall", APP)


def customer_orders_a_delivery():
    tap("Try it as a guest", seconds=90)
    wait("Ahlan, Layla")
    shot("2-menu")
    assert not look("Demo data"), "the app fell back to demo data"
    tap("^Add$", scroll=True)
    tap("^View order")
    wait("Your order")
    tap("^Delivery")
    shot("3-bag")
    tap("^Place order", scroll=True)
    wait(r"Order J-\d+")
    wait("Your driver", seconds=90)
    time.sleep(5)
    shot("4-driver-on-the-map")
    adb("shell", "input", "keyevent", "KEYCODE_BACK")
    wait("Ahlan, Layla")


def driver_shares_location():
    adb("shell", "pm", "clear", APP)
    start()
    tap("^Driver$", seconds=90, scroll=True)
    wait("Deliveries")
    # Let the simulated driver take the earlier order first, so there is only one delivery to pick.
    other_driver = call("/auth/demo", {"role": "DRIVER"})["accessToken"]
    while call("/driver/jobs", token=other_driver):
        time.sleep(1)
    customer = call("/auth/demo", {"role": "CUSTOMER"})["accessToken"]
    order = call(
        "/orders",
        {
            "branchId": call("/branches")[0]["id"],
            "fulfillment": "DELIVERY",
            "addressId": call("/addresses", token=customer)[0]["id"],
            "items": [{"menuItemId": call("/menu")[0]["id"], "quantity": 1}],
            "redeemPoints": 0,
            "payment": {"method": "CASH"},
        },
        customer,
    )
    tap("Take this delivery", seconds=60, scroll=True)
    tap("Share my live location", scroll=True)
    tap("While using the app")
    wait("Sharing your location with the customer")
    for step in range(5):
        adb("emu", "geo", "fix", str(35.1899 + step / 1000), "31.7142")
        time.sleep(4)
    shot("5-driver")
    at = call(f"/orders/{order['id']}/delivery", token=customer)
    assert at["status"] == "OUT_FOR_DELIVERY" and at["progress"] > 0.2, f"the customer sees {at}"


def main():
    OUT.mkdir(exist_ok=True)
    release, local = sys.argv[1:]
    server = start_api()
    try:
        adb("logcat", "-c")
        adb("shell", "settings", "put", "global", "hide_error_dialogs", "1")
        released_app_starts(release)
        adb("install", "-r", local)
        adb("reverse", "tcp:8080", "tcp:8080")
        start()
        customer_orders_a_delivery()
        driver_shares_location()
    except BaseException:
        shot("failed")
        raise
    finally:
        server.kill()
        log = adb("logcat", "-d", check=False)
        (OUT / "logcat.txt").write_text(log)
    crashes = [line for line in log.splitlines() if "FATAL EXCEPTION" in line or "E/flutter" in line or "E flutter" in line]
    assert not crashes, crashes
    print("ok")


if __name__ == "__main__":
    main()
