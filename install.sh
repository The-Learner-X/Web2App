#!/bin/bash
set -e

C_RESET='\033[0m'
C_BOLD='\033[1m'
C_PATH='\033[1;36m'   # Bold Cyan for file & folder paths
C_STEP='\033[1;35m'   # Bold Magenta for process/step headers
C_INFO='\033[1;34m'   # Bold Blue for status messages
C_OK='\033[1;32m'     # Bold Green for success
C_WARN='\033[1;33m'   # Bold Yellow for warnings
C_ERR='\033[1;31m'    # Bold Red for errors

p() { echo -e "${C_PATH}$1${C_RESET}"; }

bar() {
    local cur="$1"
    local tot="$2"
    local width=20
    local pct=$((cur * 100 / tot))
    local filled=$((cur * width / tot))
    local empty=$((width - filled))
    local done_bar=""
    local rem_bar=""

    for ((i = 0; i < filled; i++)); do done_bar+="#"; done
    for ((i = 0; i < empty; i++)); do rem_bar+="-"; done

    echo -e "\n${C_INFO}Progress:${C_RESET} ${C_OK}[${done_bar}${C_WARN}${rem_bar}${C_OK}]${C_RESET} ${C_BOLD}${pct}%${C_RESET} ${C_INFO}(${cur}/${tot})${C_RESET}"
}

step() { echo -e "\n${C_STEP}▶ [$1]${C_RESET} ${C_BOLD}$2${C_RESET}"; }

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"
REPO_SLUG="$(basename "$PROJECT_DIR" | tr -cs 'A-Za-z0-9._-' '-' | sed 's/^-//;s/-$//')"
REPO_SLUG="${REPO_SLUG:-webapp}"
printf "%s\n" "$PROJECT_DIR" > "$HOME/.web2app_last_dir"

echo -e "\n${C_STEP}▶ Installing Tool${C_RESET} ${C_INFO}— Updating & upgrading Termux packages in${C_RESET} $(p "$PROJECT_DIR")${C_INFO}...${C_RESET}"
pkg update -y && pkg upgrade -y

echo -e "${C_INFO}=========================================${C_RESET}"
echo -e "${C_OK}  🌐 Setting up Web2App Environment...    ${C_RESET}"
echo -e "${C_INFO}=========================================${C_RESET}"

# 1. Install required packages in Termux
step "1/6" "Installing required Termux packages..."
pkg install -y aapt2 openjdk-17 d8 apksigner zip unzip imagemagick git curl
echo -e "${C_OK}✔ Dependencies installed successfully.${C_RESET}"
bar 1 6

# 2. Request storage access for copying SDK files
step "2/6" "Requesting storage permissions..."
termux-setup-storage || true
sleep 2
echo -e "${C_OK}✔ Storage check complete.${C_RESET}"
bar 2 6

# 3. Create directory layout structure inside cloned repo
step "3/6" "Initializing project directories in $(p "$PROJECT_DIR")..."
mkdir -p web res/values res/mipmap-hdpi src/com/my/webapp build/gen build/obj
echo -e "${C_OK}✔ Directories ready at $(p "$PROJECT_DIR/web"), $(p "$PROJECT_DIR/res"), $(p "$PROJECT_DIR/src"), $(p "$PROJECT_DIR/build").${C_RESET}"
bar 3 6

# 4. Auto-locate or download android.jar and framework-res.apk
step "4/6" "Checking for Android SDK dependencies..."

if [ ! -f "android.jar" ]; then
    if [ -f "/sdcard/Download/android.jar" ]; then
        echo -e "${C_INFO}📥 Copying${C_RESET} $(p '/sdcard/Download/android.jar') ${C_INFO}->${C_RESET} $(p './android.jar')"
        cp /sdcard/Download/android.jar ./
        echo -e "${C_OK}✔ android.jar copied to $(p "$PROJECT_DIR/android.jar").${C_RESET}"
    else
        echo -e "${C_INFO}🌐 Downloading${C_RESET} $(p 'android.jar') ${C_INFO}...${C_RESET}"
        if ! curl -fSL -o android.jar https://repo1.maven.org/maven2/com/google/android/android/4.1.1.4/android-4.1.1.4.jar; then
            echo -e "${C_WARN}⚠️ Retrying download with curl -L...${C_RESET}"
            curl -L -o android.jar https://repo1.maven.org/maven2/com/google/android/android/4.1.1.4/android-4.1.1.4.jar
        fi
        echo -e "${C_OK}✔ android.jar downloaded to $(p "$PROJECT_DIR/android.jar").${C_RESET}"
    fi
else
    echo -e "${C_OK}✔ Found existing $(p "$PROJECT_DIR/android.jar").${C_RESET}"
fi

if [ ! -f "framework-res.apk" ]; then
    if [ -f "/sdcard/Download/framework-res.apk" ]; then
        echo -e "${C_INFO}📥 Copying${C_RESET} $(p '/sdcard/Download/framework-res.apk') ${C_INFO}->${C_RESET} $(p './framework-res.apk')"
        cp /sdcard/Download/framework-res.apk ./
        echo -e "${C_OK}✔ framework-res.apk copied to $(p "$PROJECT_DIR/framework-res.apk").${C_RESET}"
    elif [ -f "/system/framework/framework-res.apk" ]; then
        echo -e "${C_INFO}📥 Copying${C_RESET} $(p '/system/framework/framework-res.apk') ${C_INFO}->${C_RESET} $(p './framework-res.apk')"
        cp /system/framework/framework-res.apk ./
        echo -e "${C_OK}✔ framework-res.apk copied from $(p '/system/framework/framework-res.apk').${C_RESET}"
    else
        echo -e "${C_WARN}⚠️ Note:${C_RESET} $(p 'framework-res.apk') ${C_WARN}not found yet.${C_RESET}"
    fi
else
    echo -e "${C_OK}✔ Found existing $(p "$PROJECT_DIR/framework-res.apk").${C_RESET}"
fi
bar 4 6

# 5. Generate build.sh and web2app interactive command
step "5/6" "Creating $(p "$PROJECT_DIR/build.sh") and $(p 'web2app') CLI..."
cat << 'BUILD_EOF' > build.sh
#!/bin/bash
set -e

# ANSI color codes for terminal output
C_RESET='\033[0m'
C_BOLD='\033[1m'
C_PATH='\033[1;36m'   # Bold Cyan for file & folder paths
C_STEP='\033[1;35m'   # Bold Magenta for process/step headers
C_INFO='\033[1;34m'   # Bold Blue for status messages
C_OK='\033[1;32m'     # Bold Green for success
C_WARN='\033[1;33m'   # Bold Yellow for warnings
C_ERR='\033[1;31m'    # Bold Red for errors

p() { echo -e "${C_PATH}$1${C_RESET}"; }

bar() {
    local cur="$1"
    local tot="$2"
    local width=20
    local pct=$((cur * 100 / tot))
    local filled=$((cur * width / tot))
    local empty=$((width - filled))
    local done_bar=""
    local rem_bar=""

    for ((i = 0; i < filled; i++)); do done_bar+="#"; done
    for ((i = 0; i < empty; i++)); do rem_bar+="-"; done

    echo -e "\n${C_INFO}Progress:${C_RESET} ${C_OK}[${done_bar}${C_WARN}${rem_bar}${C_OK}]${C_RESET} ${C_BOLD}${pct}%${C_RESET} ${C_INFO}(${cur}/${tot})${C_RESET}"
}

step() { echo -e "\n${C_STEP}▶ [$1]${C_RESET} ${C_BOLD}$2${C_RESET}"; }

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"
printf "%s\n" "$PROJECT_DIR" > "$HOME/.web2app_last_dir"

if [ -f "$PROJECT_DIR/app_name.txt" ] && [ -s "$PROJECT_DIR/app_name.txt" ]; then
    APP_NAME="$(head -n 1 "$PROJECT_DIR/app_name.txt")"
elif [ -f "$PROJECT_DIR/res/values/strings.xml" ]; then
    APP_NAME="$(sed -n 's/.*<string name="app_name">\(.*\)<\/string>.*/\1/p' "$PROJECT_DIR/res/values/strings.xml" | head -n 1)"
    APP_NAME="${APP_NAME:-Web App}"
else
    APP_NAME="Web App"
fi

if [ -f "$PROJECT_DIR/apk_prefix.txt" ] && [ -s "$PROJECT_DIR/apk_prefix.txt" ]; then
    APK_PREFIX="$(head -n 1 "$PROJECT_DIR/apk_prefix.txt" | tr -cs 'A-Za-z0-9._-' '-' | sed 's/^-//;s/-$//')"
fi
APK_PREFIX="${APK_PREFIX:-$(basename "$PROJECT_DIR" | tr -cs 'A-Za-z0-9._-' '-' | sed 's/^-//;s/-$//')}"
APK_PREFIX="${APK_PREFIX:-webapp}"

# Persist versionCode across builds
VERSION_FILE="$PROJECT_DIR/version_code.txt"
if [ -f "$VERSION_FILE" ] && [ -s "$VERSION_FILE" ]; then
    VER_CODE=$(( $(head -n 1 "$VERSION_FILE" | tr -cd '0-9') + 1 ))
else
    VER_CODE=1
fi
printf "%s\n" "$VER_CODE" > "$VERSION_FILE"
VER_NAME="1.${VER_CODE}"
APK_NAME="${APK_PREFIX}.${VER_CODE}.${VER_CODE}.apk"

echo -e "${C_INFO}🚀 Building ${C_BOLD}${APP_NAME}${C_RESET}${C_INFO} (v${VER_NAME}, code ${VER_CODE}, -> ${APK_NAME}) in${C_RESET} $(p "$PROJECT_DIR")${C_INFO}...${C_RESET}"

# Step 0: SDK Check & Auto-Fetch
step "0/9" "Verifying SDK files ($(p 'framework-res.apk') & $(p 'android.jar'))..."

if [ ! -f "framework-res.apk" ]; then
    if [ -f "/system/framework/framework-res.apk" ]; then
        echo -e "${C_INFO}📦 Copying${C_RESET} $(p '/system/framework/framework-res.apk') ${C_INFO}->${C_RESET} $(p './framework-res.apk')"
        cp /system/framework/framework-res.apk ./
    elif [ -f "/sdcard/Download/framework-res.apk" ]; then
        echo -e "${C_INFO}📦 Copying${C_RESET} $(p '/sdcard/Download/framework-res.apk') ${C_INFO}->${C_RESET} $(p './framework-res.apk')"
        cp /sdcard/Download/framework-res.apk ./
    fi
fi

if [ ! -f "android.jar" ]; then
    if [ -f "/sdcard/Download/android.jar" ]; then
        echo -e "${C_INFO}📥 Copying${C_RESET} $(p '/sdcard/Download/android.jar') ${C_INFO}->${C_RESET} $(p './android.jar')"
        cp /sdcard/Download/android.jar ./
    else
        echo -e "${C_INFO}🌐 Downloading${C_RESET} $(p 'android.jar') ${C_INFO}...${C_RESET}"
        if ! curl -fSL -o android.jar https://repo1.maven.org/maven2/com/google/android/android/4.1.1.4/android-4.1.1.4.jar; then
            echo -e "${C_WARN}⚠️ Retrying download with curl -L...${C_RESET}"
            curl -L -o android.jar https://repo1.maven.org/maven2/com/google/android/android/4.1.1.4/android-4.1.1.4.jar
        fi
    fi
fi

if [ ! -f "framework-res.apk" ] || [ ! -f "android.jar" ]; then
    echo -e "${C_ERR}❌ Error:${C_RESET} $(p 'framework-res.apk') or $(p 'android.jar') missing in $(p "$PROJECT_DIR") or $(p '/sdcard/Download/')!"
    exit 1
fi
echo -e "${C_OK}✔ SDK files verified.${C_RESET}"
bar 1 10

# Step 1: Clean temporary build folder & stage web assets
step "1/9" "Preparing build workspace and staging web assets..."
rm -rf "$PROJECT_DIR/build"

if [ -z "$(find "$PROJECT_DIR/web" -maxdepth 2 -type f 2>/dev/null)" ]; then
    cat << 'WEB_DEFAULT' > "$PROJECT_DIR/web/index.html"
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Web2App</title>
  <style>
    body {
      margin: 0;
      min-height: 100vh;
      display: grid;
      place-items: center;
      background: #0f172a;
      color: #e2e8f0;
      font-family: system-ui, -apple-system, sans-serif;
      text-align: center;
      padding: 24px;
    }
    .card {
      background: #1e293b;
      border: 1px solid #334155;
      border-radius: 16px;
      padding: 28px;
      max-width: 420px;
      width: 100%;
    }
    h1 { color: #38bdf8; margin: 0 0 10px; font-size: 1.75rem; }
    p { margin: 0 0 18px; color: #94a3b8; line-height: 1.5; }
    button {
      background: #38bdf8;
      color: #0f172a;
      border: none;
      border-radius: 10px;
      padding: 12px 18px;
      font-weight: 700;
      font-size: 1rem;
      cursor: pointer;
    }
  </style>
</head>
<body>
  <div class="card">
    <h1>Web2App</h1>
    <p>Your local HTML/CSS/JS bundle is running inside a native Android WebView.</p>
    <button onclick="document.getElementById('msg').textContent = 'JS bridge active!'">Test JS</button>
    <p id="msg" style="margin-top:14px;color:#4ade80;"></p>
  </div>
</body>
</html>
WEB_DEFAULT
fi

mkdir -p "$PROJECT_DIR/build/assets"
cp -r "$PROJECT_DIR/web/." "$PROJECT_DIR/build/assets/"
echo -e "${C_OK}✔ Web assets staged in $(p "$PROJECT_DIR/build/assets"); custom files preserved.${C_RESET}"
bar 2 10

# Step 2: App Icon
step "2/9" "Checking app icon at $(p "$PROJECT_DIR/res/mipmap-hdpi/ic_launcher.png")..."
if [ -f "$PROJECT_DIR/icon.png" ]; then
    magick "$PROJECT_DIR/icon.png" -resize 72x72! res/mipmap-hdpi/ic_launcher.png
    echo -e "${C_OK}✔ Applied custom icon from $(p 'icon.png').${C_RESET}"
elif [ ! -f "res/mipmap-hdpi/ic_launcher.png" ]; then
    magick -size 72x72 xc:'#0f172a' -fill '#38bdf8' -gravity center -pointsize 32 -draw "text 0,0 'W'" res/mipmap-hdpi/ic_launcher.png
    echo -e "${C_OK}✔ Default app icon created.${C_RESET}"
else
    echo -e "${C_OK}✔ Keeping existing $(p 'res/mipmap-hdpi/ic_launcher.png').${C_RESET}"
fi
bar 3 10

# Step 3: Strings
step "3/9" "Checking string resources at $(p "$PROJECT_DIR/res/values/strings.xml")..."
if [ -f "$PROJECT_DIR/app_name.txt" ] && [ -s "$PROJECT_DIR/app_name.txt" ]; then
    cat << STRINGS > res/values/strings.xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">${APP_NAME}</string>
</resources>
STRINGS
elif [ ! -f "res/values/strings.xml" ]; then
    cat << 'STRINGS' > res/values/strings.xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">Web App</string>
</resources>
STRINGS
fi
echo -e "${C_OK}✔ strings.xml ready (${C_BOLD}${APP_NAME}${C_RESET}).${C_RESET}"
bar 4 10

# Step 4: AndroidManifest.xml
step "4/9" "Preparing manifest at $(p "$PROJECT_DIR/AndroidManifest.xml")..."
if [ ! -f "AndroidManifest.xml" ]; then
    cat << MANIFEST > AndroidManifest.xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="com.my.webapp"
    android:versionCode="${VER_CODE}"
    android:versionName="${VER_NAME}">

    <uses-sdk android:minSdkVersion="21" android:targetSdkVersion="30" />
    <uses-permission android:name="android.permission.INTERNET" />

    <application
        android:label="@string/app_name"
        android:icon="@mipmap/ic_launcher"
        android:theme="@android:style/Theme.NoTitleBar.Fullscreen"
        android:usesCleartextTraffic="true"
        android:hasCode="true">

        <activity android:name=".MainActivity" android:exported="true"
            android:configChanges="orientation|screenSize|keyboardHidden">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
MANIFEST
else
    sed -i -E "s/android:versionCode=\"[0-9]+\"/android:versionCode=\"${VER_CODE}\"/" AndroidManifest.xml
    sed -i -E "s/android:versionName=\"[^\"]+\"/android:versionName=\"${VER_NAME}\"/" AndroidManifest.xml
fi
echo -e "${C_OK}✔ AndroidManifest.xml ready (versionCode=${VER_CODE}).${C_RESET}"
bar 5 10

# Step 5: Java WebView Activity
step "5/9" "Checking WebView activity in $(p "$PROJECT_DIR/src/com/my/webapp/")..."
if [ -z "$(find "$PROJECT_DIR/src" -name "*.java" 2>/dev/null)" ]; then
    cat << 'MAIN' > src/com/my/webapp/MainActivity.java
package com.my.webapp;

import android.app.Activity;
import android.os.Bundle;
import android.webkit.WebChromeClient;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

public class MainActivity extends Activity {
    private WebView webView;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        webView = new WebView(this);
        WebSettings settings = webView.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setAllowFileAccess(true);
        settings.setAllowFileAccessFromFileURLs(true);
        settings.setAllowUniversalAccessFromFileURLs(true);

        webView.setWebViewClient(new WebViewClient());
        webView.setWebChromeClient(new WebChromeClient());

        setContentView(webView);
        webView.loadUrl("file:///android_asset/index.html");
    }

    @Override
    public void onBackPressed() {
        if (webView != null && webView.canGoBack()) {
            webView.goBack();
        } else {
            super.onBackPressed();
        }
    }
}
MAIN
    echo -e "${C_OK}✔ Default MainActivity.java written.${C_RESET}"
else
    echo -e "${C_OK}✔ Keeping existing Java sources in $(p 'src/').${C_RESET}"
fi
bar 6 10

# Step 6: Compile & Link Resources + Java -> DEX + Assets
step "6/9" "Compiling resources, assets, Java classes & DEX bytecode..."
rm -f "$APK_NAME"

aapt2 compile --dir res -o build/resources.zip
aapt2 link -o build/unaligned.apk -I framework-res.apk --manifest AndroidManifest.xml build/resources.zip --java build/gen

JAVA_FILES=$(find "$PROJECT_DIR/src" -name "*.java")
R_JAVA=$(find "$PROJECT_DIR/build/gen" -name "R.java" 2>/dev/null || true)
javac --release 11 -d build/obj -classpath "android.jar:build/gen" $JAVA_FILES $R_JAVA

JAVA_LIB_OPT=""
if [ -d "$PREFIX/lib/jvm/java-17-openjdk" ]; then
    JAVA_LIB_OPT="--lib $PREFIX/lib/jvm/java-17-openjdk"
elif [ -n "$JAVA_HOME" ] && [ -d "$JAVA_HOME" ]; then
    JAVA_LIB_OPT="--lib $JAVA_HOME"
fi

d8 --output build/ --classpath android.jar $JAVA_LIB_OPT $(find build/obj -name "*.class")
cd build
zip -uj unaligned.apk classes.dex >/dev/null
if [ -d "assets" ] && [ "$(ls -A assets)" ]; then
    zip -rq unaligned.apk assets
fi
cd ..
echo -e "${C_OK}✔ Compiled resources, injected $(p 'build/classes.dex') and $(p 'assets/').${C_RESET}"
bar 7 10

# Step 7: Align APK
step "7/9" "Aligning APK package..."
if command -v zipalign &> /dev/null; then
    zipalign -v -p 4 build/unaligned.apk build/aligned.apk >/dev/null
    echo -e "${C_OK}✔ Aligned to $(p 'build/aligned.apk').${C_RESET}"
else
    cp build/unaligned.apk build/aligned.apk
    echo -e "${C_WARN}⚠️ zipalign not found; copied $(p 'build/unaligned.apk') -> $(p 'build/aligned.apk').${C_RESET}"
fi
bar 8 10

# Step 8: Sign APK with persistent keystore
step "8/9" "Signing APK with persistent keystore..."
KEYSTORE_FILE="$PROJECT_DIR/web2app.jks"
KEY_ALIAS="key"
KEY_PASS="The-Learner-X"

if [ ! -f "$KEYSTORE_FILE" ]; then
    echo -e "${C_INFO}🔑 Generating persistent keystore at${C_RESET} $(p "$KEYSTORE_FILE")${C_INFO}...${C_RESET}"
    keytool -genkeypair -v -keystore "$KEYSTORE_FILE" \
        -alias "$KEY_ALIAS" -keyalg RSA -keysize 2048 -validity 10000 \
        -storepass "$KEY_PASS" -keypass "$KEY_PASS" \
        -dname "CN=Web2App, OU=Dev, O=Local, L=Pune, S=MH, C=IN" >/dev/null 2>&1
fi

apksigner sign --ks "$KEYSTORE_FILE" \
    --ks-pass "pass:$KEY_PASS" \
    --key-pass "pass:$KEY_PASS" \
    --ks-key-alias "$KEY_ALIAS" \
    --min-sdk-version 21 \
    --out "$APK_NAME" build/aligned.apk
echo -e "${C_OK}✔ Signed APK at $(p "$PROJECT_DIR/$APK_NAME").${C_RESET}"
bar 9 10

# Step 9: Export APK
step "9/9" "Exporting APK to storage..."
if [ -d "/sdcard/Download" ]; then
    cp "$APK_NAME" "/sdcard/Download/$APK_NAME"
    echo -e "\n${C_OK}=== SUCCESS!${C_RESET} $(p "$PROJECT_DIR/$APK_NAME") ${C_OK}saved to${C_RESET} $(p "/sdcard/Download/$APK_NAME") ${C_OK}===${C_RESET}"
else
    echo -e "\n${C_OK}=== SUCCESS!${C_RESET} $(p "$PROJECT_DIR/$APK_NAME") ${C_OK}built ===${C_RESET}"
fi
bar 10 10
BUILD_EOF

cat << WEB2APP_EOF > web2app
#!/bin/bash
set -e

C_RESET='\033[0m'
C_BOLD='\033[1m'
C_PATH='\033[1;36m'
C_STEP='\033[1;35m'
C_INFO='\033[1;34m'
C_OK='\033[1;32m'
C_WARN='\033[1;33m'
C_ERR='\033[1;31m'

p() { echo -e "\${C_PATH}\$1\${C_RESET}"; }

PROJECT_DIR="${PROJECT_DIR}"
if [ -d "\$PWD/web" ] || [ -f "\$PWD/build.sh" ]; then
    PROJECT_DIR="\$PWD"
elif [ -f "\$HOME/.web2app_last_dir" ] && [ -d "\$(cat "\$HOME/.web2app_last_dir")" ]; then
    PROJECT_DIR="\$(cat "\$HOME/.web2app_last_dir")"
fi
cd "\$PROJECT_DIR"
printf "%s\n" "\$PROJECT_DIR" > "\$HOME/.web2app_last_dir"

generate_new_keystore() {
    local ks_file="\$PROJECT_DIR/web2app.jks"
    echo -e "\n\${C_STEP}▶ [3] Generate / Replace Persistent Keystore\${C_RESET}"

    if [ -f "\$ks_file" ]; then
        echo -e "\${C_WARN}⚠️ Existing keystore found at \$(p "\$ks_file").\${C_RESET}"
        echo -e "\${C_WARN}   Replacing it means future APKs cannot overwrite an already-installed APK without uninstalling first.\${C_RESET}"
        read -r -p "\$(echo -e "\${C_BOLD}Overwrite existing web2app.jks? [y/N]: \${C_RESET}")" confirm
        if [[ ! "\$confirm" =~ ^[Yy]\$ ]]; then
            echo -e "\${C_INFO}Cancelled. Keeping existing keystore.\${C_RESET}"
            return 0
        fi
        rm -f "\$ks_file"
    fi

    read -r -p "\$(echo -e "\${C_BOLD}Key alias [default: key]: \${C_RESET}")" new_alias
    new_alias="\${new_alias:-key}"

    read -r -p "\$(echo -e "\${C_BOLD}Keystore password (min 6 chars) [default: The-Learner-X]: \${C_RESET}")" new_pass
    new_pass="\${new_pass:-The-Learner-X}"

    if [ "\${#new_pass}" -lt 6 ]; then
        echo -e "\${C_ERR}❌ Password must be at least 6 characters.\${C_RESET}"
        return 1
    fi

    echo -e "\${C_INFO}🔑 Generating PKCS12 keystore at \$(p "\$ks_file")...\${C_RESET}"
    keytool -genkeypair -v -keystore "\$ks_file" \
        -alias "\$new_alias" -keyalg RSA -keysize 2048 -validity 10000 \
        -storepass "\$new_pass" -keypass "\$new_pass" \
        -dname "CN=Web2App, OU=Dev, O=Local, L=Pune, S=MH, C=IN" >/dev/null 2>&1

    if [ -f "\$PROJECT_DIR/build.sh" ]; then
        sed -i -E "s|^KEY_ALIAS=.*|KEY_ALIAS=\"\${new_alias}\"|" "\$PROJECT_DIR/build.sh"
        sed -i -E "s|^KEY_PASS=.*|KEY_PASS=\"\${new_pass}\"|" "\$PROJECT_DIR/build.sh"
        echo -e "\${C_OK}✔ Synced KEY_ALIAS and KEY_PASS into \$(p "\$PROJECT_DIR/build.sh").\${C_RESET}"
    fi

    echo -e "\${C_OK}✔ Keystore generated at \$(p "\$ks_file") (alias: \${new_alias}).\${C_RESET}"
}

change_app_name() {
    local current_name="Web App"
    if [ -f "\$PROJECT_DIR/app_name.txt" ] && [ -s "\$PROJECT_DIR/app_name.txt" ]; then
        current_name="\$(head -n 1 "\$PROJECT_DIR/app_name.txt")"
    fi

    echo -e "\n\${C_STEP}▶ [F] Change App Name\${C_RESET}"
    echo -e "\${C_INFO}Current app name:\${C_RESET} \${C_BOLD}\${current_name}\${C_RESET}"
    read -r -p "\$(echo -e "\${C_BOLD}Enter new app name: \${C_RESET}")" new_name

    if [ -z "\$new_name" ]; then
        echo -e "\${C_WARN}⚠️ App name cannot be empty. Keeping '\${current_name}'.\${C_RESET}"
        return 0
    fi

    printf "%s\n" "\$new_name" > "\$PROJECT_DIR/app_name.txt"
    mkdir -p "\$PROJECT_DIR/res/values"
    cat << STRINGS_EOF > "\$PROJECT_DIR/res/values/strings.xml"
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">\${new_name}</string>
</resources>
STRINGS_EOF
    echo -e "\${C_OK}✔ App name updated to '\${new_name}' in \$(p "\$PROJECT_DIR/app_name.txt") and \$(p "\$PROJECT_DIR/res/values/strings.xml").\${C_RESET}"
}

pick_file_interactive() {
    local pattern="\$1"
    local search_root="\$2"
    local query=""
    local matches=()

    echo -e "\n\${C_INFO}🔎 Interactive File Search\${C_RESET} (\${C_WARN}pattern: \${pattern}\${C_RESET})"
    read -r -p "\$(echo -e "\${C_BOLD}Enter filename keyword (or press Enter to list recent matches): \${C_RESET}")" query

    if [ "\$pattern" = "img" ]; then
        if [ -n "\$query" ]; then
            mapfile -t matches < <(find "\$search_root" /sdcard -maxdepth 5 -type f \( -iname "*\${query}*.png" -o -iname "*\${query}*.jpg" -o -iname "*\${query}*.jpeg" \) 2>/dev/null | head -n 15 || true)
        else
            mapfile -t matches < <(find "\$search_root" /sdcard -maxdepth 4 -type f \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" \) 2>/dev/null | head -n 15 || true)
        fi
    elif [ -n "\$query" ]; then
        mapfile -t matches < <(find "\$search_root" /sdcard -maxdepth 5 -iname "*\${query}*\${pattern}" 2>/dev/null | head -n 15 || true)
    else
        mapfile -t matches < <(find "\$search_root" /sdcard -maxdepth 4 -iname "*\${pattern}" 2>/dev/null | head -n 15 || true)
    fi

    if [ "\${#matches[@]}" -eq 0 ]; then
        echo -e "\${C_WARN}⚠️ No matching files found automatically.\${C_RESET}"
        read -r -p "\$(echo -e "\${C_BOLD}Enter full file path manually (or leave blank to cancel): \${C_RESET}")" manual_path
        if [ -n "\$manual_path" ] && [ -f "\$manual_path" ]; then
            SELECTED_FILE="\$manual_path"
            return 0
        fi
        SELECTED_FILE=""
        return 1
    fi

    echo -e "\n\${C_STEP}Found files:\${C_RESET}"
    local idx=1
    for f in "\${matches[@]}"; do
        echo -e "  \${C_BOLD}\${idx})\${C_RESET} \$(p "\$f")"
        idx=\$((idx + 1))
    done
    echo -e "  \${C_BOLD}0)\${C_RESET} Enter custom path / Cancel"

    read -r -p "\$(echo -e "\${C_BOLD}Select file number: \${C_RESET}")" choice
    if [[ "\$choice" =~ ^[0-9]+\$ ]] && [ "\$choice" -ge 1 ] && [ "\$choice" -le "\${#matches[@]}" ]; then
        SELECTED_FILE="\${matches[\$((choice - 1))]}"
        return 0
    elif [ "\$choice" = "0" ]; then
        read -r -p "\$(echo -e "\${C_BOLD}Enter full file path (or blank to cancel): \${C_RESET}")" manual_path
        if [ -n "\$manual_path" ] && [ -f "\$manual_path" ]; then
            SELECTED_FILE="\$manual_path"
            return 0
        fi
    fi

    SELECTED_FILE=""
    return 1
}

append_to_target() {
    local src_file="\$1"
    local dest_file="\$2"
    local mode="\${3:-append}"

    mkdir -p "\$(dirname "\$dest_file")"
    if [ "\$mode" = "replace" ]; then
        cp "\$src_file" "\$dest_file"
        echo -e "\${C_OK}✔ Replaced \$(p "\$dest_file") using \$(p "\$src_file").\${C_RESET}"
    else
        {
            echo ""
            echo "<!-- Appended from \$(basename "\$src_file") -->"
            cat "\$src_file"
        } >> "\$dest_file"
        echo -e "\${C_OK}✔ Appended \$(p "\$src_file") into \$(p "\$dest_file").\${C_RESET}"
    fi
}

create_new_main_file() {
    echo -e "\n\${C_STEP}▶ [E] Create New Main File\${C_RESET}"
    echo -e "  \${C_BOLD}1)\${C_RESET} AndroidManifest (\$(p "\$PROJECT_DIR/AndroidManifest.xml"))"
    echo -e "  \${C_BOLD}2)\${C_RESET} Web page / HTML (\$(p "\$PROJECT_DIR/web/"))"
    echo -e "  \${C_BOLD}3)\${C_RESET} WebView Activity (\$(p "\$PROJECT_DIR/src/com/my/webapp/"))"
    read -r -p "\$(echo -e "\${C_BOLD}Choose file type [1-3]: \${C_RESET}")" ftype

    case "\$ftype" in
        1)
            read -r -p "\$(echo -e "\${C_BOLD}Package name [default: com.my.webapp]: \${C_RESET}")" pkg_name
            pkg_name="\${pkg_name:-com.my.webapp}"
            cat << EOF > "\$PROJECT_DIR/AndroidManifest.xml"
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="\${pkg_name}"
    android:versionCode="1"
    android:versionName="1.0">

    <uses-sdk android:minSdkVersion="21" android:targetSdkVersion="30" />
    <uses-permission android:name="android.permission.INTERNET" />

    <application
        android:label="@string/app_name"
        android:icon="@mipmap/ic_launcher"
        android:theme="@android:style/Theme.NoTitleBar.Fullscreen"
        android:usesCleartextTraffic="true"
        android:hasCode="true">
        <activity android:name=".MainActivity" android:exported="true"
            android:configChanges="orientation|screenSize|keyboardHidden">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
EOF
            echo -e "\${C_OK}✔ Created \$(p "\$PROJECT_DIR/AndroidManifest.xml").\${C_RESET}"
            ;;
        2)
            read -r -p "\$(echo -e "\${C_BOLD}HTML file name without .html [default: index]: \${C_RESET}")" html_name
            html_name="\${html_name:-index}"
            mkdir -p "\$PROJECT_DIR/web"
            local html_path="\$PROJECT_DIR/web/\${html_name}.html"
            cat << EOF > "\$html_path"
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>\${html_name}</title>
  <style>
    body { font-family: system-ui, sans-serif; background: #0f172a; color: #38bdf8; display: grid; place-items: center; min-height: 100vh; margin: 0; }
  </style>
</head>
<body>
  <h1>\${html_name}.html</h1>
</body>
</html>
EOF
            echo -e "\${C_OK}✔ Created web file \$(p "\$html_path").\${C_RESET}"
            ;;
        3)
            read -r -p "\$(echo -e "\${C_BOLD}Activity class name without .java [default: MainActivity]: \${C_RESET}")" act_name
            act_name="\${act_name:-MainActivity}"
            mkdir -p "\$PROJECT_DIR/src/com/my/webapp"
            local act_path="\$PROJECT_DIR/src/com/my/webapp/\${act_name}.java"
            cat << EOF > "\$act_path"
package com.my.webapp;

import android.app.Activity;
import android.os.Bundle;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

public class \${act_name} extends Activity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        WebView wv = new WebView(this);
        WebSettings settings = wv.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setAllowFileAccess(true);
        settings.setAllowFileAccessFromFileURLs(true);
        settings.setAllowUniversalAccessFromFileURLs(true);
        wv.setWebViewClient(new WebViewClient());
        setContentView(wv);
        wv.loadUrl("file:///android_asset/index.html");
    }
}
EOF
            echo -e "\${C_OK}✔ Created activity \$(p "\$act_path").\${C_RESET}"
            ;;
        *)
            echo -e "\${C_WARN}⚠️ Invalid selection.\${C_RESET}"
            ;;
    esac
}

main_file_edits_menu() {
    while true; do
        echo -e "\n\${C_INFO}=========================================\${C_RESET}"
        echo -e "\${C_STEP}  1) Main File Edits or Create New File\${C_RESET}"
        echo -e "\${C_INFO}=========================================\${C_RESET}"
        echo -e "  \${C_BOLD}A)\${C_RESET} Edit AndroidManifest"
        echo -e "  \${C_BOLD}B)\${C_RESET} WebView Activity (.java)"
        echo -e "  \${C_BOLD}C)\${C_RESET} Web files (.html / .css / .js)"
        echo -e "  \${C_BOLD}D)\${C_RESET} Change icon (.png / .jpg)"
        echo -e "  \${C_BOLD}E)\${C_RESET} Create new file (AndroidManifest / HTML / Activity)"
        echo -e "  \${C_BOLD}F)\${C_RESET} Change app name"
        echo -e "  \${C_BOLD}0)\${C_RESET} Back to main menu"
        read -r -p "\$(echo -e "\${C_BOLD}Select option [A/B/C/D/E/F/0]: \${C_RESET}")" sub_opt

        case "\${sub_opt^^}" in
            A)
                if pick_file_interactive ".xml" "\$PROJECT_DIR"; then
                    echo -e "  \${C_BOLD}1)\${C_RESET} Append content to \$(p "\$PROJECT_DIR/AndroidManifest.xml")"
                    echo -e "  \${C_BOLD}2)\${C_RESET} Replace \$(p "\$PROJECT_DIR/AndroidManifest.xml")"
                    read -r -p "\$(echo -e "\${C_BOLD}Choose [1/2]: \${C_RESET}")" m_mode
                    if [ "\$m_mode" = "2" ]; then
                        append_to_target "\$SELECTED_FILE" "\$PROJECT_DIR/AndroidManifest.xml" "replace"
                    else
                        append_to_target "\$SELECTED_FILE" "\$PROJECT_DIR/AndroidManifest.xml" "append"
                    fi
                fi
                ;;
            B)
                if pick_file_interactive ".java" "\$PROJECT_DIR"; then
                    mkdir -p "\$PROJECT_DIR/src/com/my/webapp"
                    local target_act="\$PROJECT_DIR/src/com/my/webapp/\$(basename "\$SELECTED_FILE")"
                    append_to_target "\$SELECTED_FILE" "\$target_act" "replace"
                fi
                ;;
            C)
                echo -e "  \${C_BOLD}1)\${C_RESET} Import HTML file (.html)"
                echo -e "  \${C_BOLD}2)\${C_RESET} Import CSS file (.css)"
                echo -e "  \${C_BOLD}3)\${C_RESET} Import JS file (.js)"
                read -r -p "\$(echo -e "\${C_BOLD}Choose asset type [1-3]: \${C_RESET}")" w_type
                local ext=".html"
                [ "\$w_type" = "2" ] && ext=".css"
                [ "\$w_type" = "3" ] && ext=".js"
                if pick_file_interactive "\$ext" "\$PROJECT_DIR"; then
                    mkdir -p "\$PROJECT_DIR/web"
                    local target_web="\$PROJECT_DIR/web/\$(basename "\$SELECTED_FILE")"
                    append_to_target "\$SELECTED_FILE" "\$target_web" "replace"
                fi
                ;;
            D)
                if pick_file_interactive "img" "\$PROJECT_DIR"; then
                    mkdir -p "\$PROJECT_DIR/res/mipmap-hdpi"
                    magick "\$SELECTED_FILE" -resize 72x72! "\$PROJECT_DIR/icon.png"
                    cp "\$PROJECT_DIR/icon.png" "\$PROJECT_DIR/res/mipmap-hdpi/ic_launcher.png"
                    echo -e "\${C_OK}✔ Updated app icon from \$(p "\$SELECTED_FILE") -> \$(p "\$PROJECT_DIR/res/mipmap-hdpi/ic_launcher.png").\${C_RESET}"
                fi
                ;;
            E)
                create_new_main_file
                ;;
            F)
                change_app_name
                ;;
            0)
                break
                ;;
            *)
                echo -e "\${C_WARN}⚠️ Invalid option. Please enter A, B, C, D, E, F, or 0.\${C_RESET}"
                ;;
        esac
    done
}

while true; do
    echo -e "\n\${C_INFO}=========================================\${C_RESET}"
    echo -e "\${C_OK}  🎛️  Web2App Interactive Mode (\${C_PATH}web2app\${C_OK})\${C_RESET}"
    echo -e "\${C_INFO}=========================================\${C_RESET}"
    echo -e "  \${C_BOLD}1)\${C_RESET} Main file edits or create new file (A-F)"
    echo -e "  \${C_BOLD}2)\${C_RESET} Compile app now (\$(p './build.sh'))"
    echo -e "  \${C_BOLD}3)\${C_RESET} Generate / Replace Keystore (\$(p 'web2app.jks'))"
    echo -e "  \${C_BOLD}4)\${C_RESET} Show ready message"
    echo -e "  \${C_BOLD}5)\${C_RESET} Exit"
    read -r -p "\$(echo -e "\${C_BOLD}Select option [1-5]: \${C_RESET}")" menu_opt

    case "\$menu_opt" in
        1)
            main_file_edits_menu
            ;;
        2)
            "\$PROJECT_DIR/build.sh"
            ;;
        3)
            generate_new_keystore
            ;;
        4)
            echo -e "\n\${C_INFO}=========================================\${C_RESET}"
            echo -e " \${C_OK}Tool install succesfully now run \"./build.sh\" to compile app\${C_RESET}"
            echo -e "\${C_INFO}=========================================\${C_RESET}"
            ;;
        5)
            break
            ;;
        *)
            echo -e "\${C_WARN}⚠️ Please enter a number between 1 and 5.\${C_RESET}"
            ;;
    esac
done
WEB2APP_EOF

echo -e "${C_OK}✔ Created $(p "$PROJECT_DIR/build.sh") and $(p "$PROJECT_DIR/web2app").${C_RESET}"
bar 5 6

# 6. Set executable permissions & install web2app into $PREFIX/bin
step "6/6" "Setting executable permissions and registering $(p 'web2app') command..."
chmod +x "$PROJECT_DIR/build.sh" "$PROJECT_DIR/web2app"
if [ -n "$PREFIX" ] && [ -d "$PREFIX/bin" ]; then
    cp "$PROJECT_DIR/web2app" "$PREFIX/bin/web2app"
    chmod +x "$PREFIX/bin/web2app"
    echo -e "${C_OK}✔ Installed $(p "$PREFIX/bin/web2app") (run $(p 'web2app') anytime).${C_RESET}"
fi
bar 6 6

echo -e "\n${C_INFO}=========================================${C_RESET}"
echo -e " ${C_OK}Tool install succesfully now run \"./build.sh\" to compile app${C_RESET}"
echo -e " ${C_INFO}Tip: Run $(p 'web2app') anytime to open interactive file/build menu.${C_RESET}"
echo -e "${C_INFO}=========================================${C_RESET}"
