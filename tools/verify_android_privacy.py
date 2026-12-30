"""Validate Android release policy against bundletool dump manifest output."""
from pathlib import Path
import sys
from xml.etree import ElementTree as ET

android = "{http://schemas.android.com/apk/res/android}"
manifest = ET.parse(sys.argv[1]).getroot()
app = manifest.find("application")
assert manifest.get("package") == "app.paisaro.paisaro"
assert manifest.find("uses-sdk").get(android + "targetSdkVersion") == "36"
for key in ("allowBackup", "usesCleartextTraffic", "fullBackupContent"):
    assert app.get(android + key) in ("false", "0"), key
for key in ("debuggable", "testOnly"):
    assert app.get(android + key, "false") in ("false", "0"), key
assert app.get(android + "dataExtractionRules")
permissions = {item.get(android + "name") for item in manifest
               if item.tag.startswith("uses-permission")}
allowed = {"android.permission." + name for name in (
    "VIBRATE", "USE_BIOMETRIC", "USE_FINGERPRINT", "POST_NOTIFICATIONS",
    "RECEIVE_BOOT_COMPLETED")} | {"app.paisaro.paisaro.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION"}
assert not permissions - allowed, permissions - allowed
for item in app:
    if item.get(android + "exported") == "true":
        name = item.get(android + "name")
        assert name == "app.paisaro.paisaro.MainActivity" or (
            name == "androidx.profileinstaller.ProfileInstallReceiver"
            and item.get(android + "permission") == "android.permission.DUMP"
        ), name
rules = ET.parse(Path(__file__).resolve().parents[1] /
                 "android/app/src/main/res/xml/data_extraction_rules.xml").getroot()
domains = set("root file database sharedpref external device_root device_file device_database device_sharedpref".split())
for route in ("cloud-backup", "device-transfer", "cross-platform-transfer"):
    section = rules.find(route)
    assert section is not None and not section.findall("include"), route
    excluded = {x.get("domain") for x in section.findall("exclude") if x.get("path") == "."}
    assert excluded == domains, (route, excluded)
print("Release", manifest.get(android + "versionName"), manifest.get(android + "versionCode"))
print("Permissions", sorted(permissions))
print("PASS release manifest and Android extraction source rules")
