#!/usr/bin/env python3
"""Apply the maintained dual-target overlay to a clean AVBox checkout."""
from pathlib import Path
import re

gradle = Path("app/build.gradle.kts")
if not gradle.is_file():
    raise SystemExit("Expected AVBox app/build.gradle.kts was not found")
source = gradle.read_text(encoding="utf-8")

if 'create("mobile")' not in source and 'create("tv")' not in source:
    anchor = re.search(r'(?m)^\s*signingConfigs\s*\{', source)
    if not anchor:
        raise SystemExit("Could not find signingConfigs insertion point; refusing to patch unknown Gradle layout")
    flavors = '''
    flavorDimensions += "client"
    productFlavors {
        create("mobile") {
            dimension = "client"
            applicationId = "com.youhuyan.media"
        }
        create("tv") {
            dimension = "client"
            applicationId = "com.youhuyan.media.tv"
        }
    }

'''
    source = source[:anchor.start()] + flavors + source[anchor.start():]
elif not ('create("mobile")' in source and 'create("tv")' in source):
    raise SystemExit("Partial flavor configuration detected; refusing ambiguous patch")

source = source.replace(
    'output.outputFileName.set("AVBox_${variant.buildType}.apk")',
    'output.outputFileName.set("YouHuYan_${variant.name}.apk")'
)
gradle.write_text(source, encoding="utf-8")

# Apply the app's public-facing name without changing the upstream icon artwork.
string_files = list(Path("app/src/main/res").glob("values*/strings.xml"))
base_strings = Path("app/src/main/res/values/strings.xml")
if base_strings not in string_files:
    raise SystemExit("AVBox base strings.xml not found")
for strings in string_files:
    strings_source = strings.read_text(encoding="utf-8")
    strings_source, replacements = re.subn(
        r'(<string name="app_name">).*?(</string>)',
        r'\1尤湖沿影视\2',
        strings_source,
        count=1,
    )
    if replacements:
        strings.write_text(strings_source, encoding="utf-8")

# Android TV launchers expect a wide banner asset (320x180dp).
banner = Path("app/src/main/res/drawable/tv_banner.xml")
banner.parent.mkdir(parents=True, exist_ok=True)
banner.write_text("""<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="320dp"
    android:height="180dp"
    android:viewportWidth="320"
    android:viewportHeight="180">
    <path android:fillColor="#14243A" android:pathData="M0,0h320v180h-320z" />
    <path android:fillColor="#234C70" android:pathData="M0,132h320v48h-320z" />
    <path android:fillColor="#FFFFFF" android:pathData="M136,48h48a12,12 0,0 1,12 12v60a12,12 0,0 1,-12 12h-48a12,12 0,0 1,-12 -12v-60a12,12 0,0 1,12 -12z" />
    <path android:fillColor="#14243A" android:pathData="M150,66l32,24 -32,24z" />
</vector>
""", encoding="utf-8")


# Give DPAD focus a visible ring on cards; Compose clickable handles focus navigation.
card = Path("app/src/main/java/com/github/avbox/osc/ui/components/PressableCard.kt")
if not card.is_file():
    raise SystemExit("PressableCard.kt not found; refusing to skip TV focus affordance")
card_source = card.read_text(encoding="utf-8")
if "collectIsFocusedAsState" not in card_source:
    card_source = card_source.replace(
        "import androidx.compose.foundation.interaction.collectIsPressedAsState",
        "import androidx.compose.foundation.interaction.collectIsPressedAsState\nimport androidx.compose.foundation.interaction.collectIsFocusedAsState"
    )
    card_source = card_source.replace(
        "import androidx.compose.foundation.background",
        "import androidx.compose.foundation.background"
    )
    if "import androidx.compose.foundation.border" not in card_source:
        card_source = card_source.replace(
            "import androidx.compose.foundation.interaction.MutableInteractionSource",
            "import androidx.compose.foundation.border\nimport androidx.compose.foundation.interaction.MutableInteractionSource"
        )
    if "import androidx.compose.material3.MaterialTheme" not in card_source:
        card_source = card_source.replace(
            "import androidx.compose.foundation.shape.RoundedCornerShape",
            "import androidx.compose.foundation.shape.RoundedCornerShape\nimport androidx.compose.material3.MaterialTheme"
        )
    card_source = card_source.replace(
        "val pressed by interactionSource.collectIsPressedAsState()",
        "val pressed by interactionSource.collectIsPressedAsState()\n    val focused by interactionSource.collectIsFocusedAsState()"
    )
    card_source = card_source.replace(
        ".clip(shape)\n            .combinedClickable(",
        ".clip(shape)\n            .border(width = if (focused) 3.dp else 0.dp, color = MaterialTheme.colorScheme.primary, shape = shape)\n            .combinedClickable("
    )
    card.write_text(card_source, encoding="utf-8")

tv_manifest = Path("app/src/tv/AndroidManifest.xml")
tv_manifest.parent.mkdir(parents=True, exist_ok=True)
tv_manifest.write_text("""<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-feature
        android:name="android.software.leanback"
        android:required="true" />
    <application>
        <activity
            android:name=".ui.MainActivity"
            android:screenOrientation="landscape" />
        <activity-alias
            android:name=".TvLauncherActivity"
            android:targetActivity=".ui.MainActivity"
            android:exported="true"
            android:label="@string/app_name"
            android:banner="@drawable/tv_banner">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LEANBACK_LAUNCHER" />
            </intent-filter>
        </activity-alias>
    </application>
</manifest>
""", encoding="utf-8")
# The upstream BaseActivity reapplies a portrait policy on narrow devices,
# overriding the TV flavor's manifest screenOrientation. Keep the phone policy
# unchanged, but force every TV-flavor Activity to remain landscape.
base_activity = Path("app/src/main/java/com/github/avbox/osc/ui/base/BaseActivity.kt")
if not base_activity.is_file():
    raise SystemExit("AVBox BaseActivity.kt not found; refusing to ship a TV build without the orientation fix")
base_source = base_activity.read_text(encoding="utf-8")
tv_orientation_guard = 'if (packageName == "com.youhuyan.media.tv")'
if tv_orientation_guard not in base_source:
    pattern = re.compile(r'(?ms)^    open fun orientationPolicyValue\(\): Int \{\n.*?^    \}')
    replacement = '''    open fun orientationPolicyValue(): Int {
        // The TV product flavor must stay landscape even when installed on a phone.
        if (packageName == "com.youhuyan.media.tv") {
            return ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
        }
        try {
            val configuration = super.getResources().configuration
            return if (WindowSize.shouldLockPortrait(configuration.smallestScreenWidthDp))
                ActivityInfo.SCREEN_ORIENTATION_SENSOR_PORTRAIT
            else ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
        } catch (th: Throwable) {
            AppLog.e("BaseActivity", th)
            return ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
        }
    }'''
    base_source, count = pattern.subn(lambda _: replacement, base_source, count=1)
    if count != 1:
        raise SystemExit("Could not safely patch BaseActivity orientation policy; refusing ambiguous modification")
    base_activity.write_text(base_source, encoding="utf-8")
elif "ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE" not in base_source:
    raise SystemExit("TV orientation guard exists without landscape policy; refusing ambiguous source")

print("Applied mobile/tv product flavors and TV Leanback launcher alias.")
