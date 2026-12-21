


# Сборка

```bash
mkdir -p ~/keys/oneir-settings 
cd ~/keys/oneir-settings
```

```bash
sudo python3 - ../oneir/sceneboard-profile.json settings-profile.json <<'PY'
import json, sys, uuid
p = json.load(open(sys.argv[1]))
bi = p["bundle-info"]
bi["bundle-name"] = "com.ohos.settings"
bi["apl"] = "system_basic"
p["acls"] = {"allowed-acls": [
  "ohos.permission.CONNECT_IME_ABILITY", "ohos.permission.GET_DEFAULT_APPLICATION",
  "ohos.permission.GET_INSTALLED_BUNDLE_LIST", "ohos.permission.GET_WIFI_INFO_INTERNAL",
  "ohos.permission.GET_WIFI_PEERS_MAC", "ohos.permission.INSTALL_BUNDLE",
  "ohos.permission.INSTALL_CLONE_BUNDLE", "ohos.permission.INTERACT_ACROSS_LOCAL_ACCOUNTS_EXTENSION",
  "ohos.permission.LISTEN_BUNDLE_CHANGE", "ohos.permission.MANAGE_WIFI_CONNECTION",
  "ohos.permission.MANAGE_WIFI_HOTSPOT", "ohos.permission.NETWORK_SIMULATE",
  "ohos.permission.NOTIFICATION_CONTROLLER", "ohos.permission.SET_DEFAULT_APPLICATION",
  "ohos.permission.SET_DEVELOPER_MODE", "ohos.permission.START_INVISIBLE_ABILITY",
  "ohos.permission.UNINSTALL_CLONE_BUNDLE", "ohos.permission.WRITE_ACCESSIBILITY_CONFIG",
  "ohos.permission.WRITE_APP_LOCK"]}
p["uuid"] = str(uuid.uuid4())
json.dump(p, open(sys.argv[2], "w"), indent=2, ensure_ascii=False)
PY
sudo cp ../oneir/oneir.p12 ../oneir/app-release.cer ../oneir/sign.conf .
sudo bash -c '
  . ./sign.conf
  java -jar /mnt/ohos/OpenHarmony7/developtools/hapsigner/dist/hap-sign-tool.jar sign-profile \
    -mode localSign -keyAlias oneir-profile -keyPwd "$KEYSTORE_PWD" \
    -profileCertFile ../oneir/ca/profile-release.cer -inFile settings-profile.json \
    -signAlg SHA256withECDSA -keystoreFile oneir.p12 -keystorePwd "$KEYSTORE_PWD" \
    -outFile settings.p7b
'
ls -l
```


Сборка:

```
cd /mnt/ohos/OpenHarmony7
docker run --rm \
  -v ohos-sdk:/sdk -v ~/keys:/keys:ro \
  -v ~/hap-work/settings:/project \
  -v $PWD/oneir/hap-builder/out:/out \
  hap-builder --sdk 7.0-Release --full --key oneir-settings 
```
