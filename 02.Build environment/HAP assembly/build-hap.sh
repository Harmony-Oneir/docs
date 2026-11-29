#!/usr/bin/env bash
# Точка входа образа hap-builder: выбирает SDK, собирает HAP, подписывает.
set -euo pipefail

SDK_ROOT=${SDK_ROOT:-/sdk}          # том с наборами разработчика
KEYS_ROOT=${KEYS_ROOT:-/keys}       # том с ключами
PROJECT=${PROJECT:-/project}        # исходники приложения
OUT=${OUT:-/out}                    # куда сложить готовые пакеты (если смонтировано)
SDK_MIRROR=${SDK_MIRROR:-https://repo.huaweicloud.com/openharmony/os}

SDK=""; SDK_URL=""; SDK_DIR=""; FULL=0
KEY=""; MODULE=""; PRODUCT="default"; MODE="release"
INSTALL=1; PRE_CMD=""; EXTRA=()

usage() {
cat <<'EOF'
Использование: build-hap [ключи] [-- доп. аргументы hvigorw]

Набор разработчика (нужен один из трёх):
  --sdk ИМЯ        имя набора в томе /sdk. Если его там нет и имя похоже на
                   выпуск (6.1-Release, 6.0-Release, 5.1.0-Release ...),
                   открытый набор скачается сам и останется в томе.
  --full          полный набор (с системными интерфейсами) вместо открытого:
                   берётся последняя успешная ежедневная сборка ветки
                   OpenHarmony-ИМЯ и хранится в томе как ИМЯ-full.
  --sdk-url АДРЕС  взять архив .tar.gz по своему адресу (например, полный
                   набор с ежедневных сборок); сохраняется под именем из --sdk.
  --sdk-dir ПУТЬ   готовый распакованный набор (каталог с ets/ js/ toolchains/).

Подпись:
  --key ИМЯ        каталог /keys/ИМЯ: *.p12, *.cer (или *.pem), *.p7b и sign.conf.
                   Без этого ключа подпись остаётся такой, как задана в проекте.

Сборка:
  --module ИМЯ     собрать один модуль (иначе все)
  --product ИМЯ    продукт, по умолчанию default
  --mode РЕЖИМ     release (по умолчанию) или debug
  --pre 'команда'  выполнить в каталоге проекта после ohpm install, до сборки
  --no-install     не запускать ohpm install
  --list           показать наборы и ключи, которые сейчас доступны
  --shell          открыть оболочку с настроенным окружением вместо сборки

Содержимое sign.conf:
  KEY_ALIAS="..."   KEY_PWD="..."   KEYSTORE_PWD="..."
  SIGN_ALG="SHA256withECDSA"        # необязательно
EOF
}

die() { echo "ОШИБКА: $*" >&2; exit 1; }
log() { echo ">>> $*"; }

SHELL_ONLY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --sdk)        SDK=$2; shift 2 ;;
    --sdk-url)    SDK_URL=$2; shift 2 ;;
    --full)       FULL=1; shift ;;
    --sdk-dir)    SDK_DIR=$2; shift 2 ;;
    --key)        KEY=$2; shift 2 ;;
    --module)     MODULE=$2; shift 2 ;;
    --product)    PRODUCT=$2; shift 2 ;;
    --mode)       MODE=$2; shift 2 ;;
    --pre)        PRE_CMD=$2; shift 2 ;;
    --no-install) INSTALL=0; shift ;;
    --shell)      SHELL_ONLY=1; shift ;;
    --list)
      echo "Наборы в $SDK_ROOT:"; ls -1 "$SDK_ROOT" 2>/dev/null | sed 's/^/  /' || true
      echo "Ключи в $KEYS_ROOT:"; ls -1 "$KEYS_ROOT" 2>/dev/null | sed 's/^/  /' || true
      exit 0 ;;
    -h|--help)    usage; exit 0 ;;
    --)           shift; EXTRA=("$@"); break ;;
    *)            usage; die "неизвестный ключ: $1" ;;
  esac
done

# ---------------------------------------------------------------- SDK ----
fetch_sdk() {  # $1 — адрес архива, $2 — каталог назначения
  local url=$1 dest=$2 tmp
  tmp=$(mktemp -d "$SDK_ROOT/.tmp.XXXXXX")
  log "Скачиваю набор: $url (несколько ГБ, берём только часть для Linux)"
  curl -fL --retry 3 "$url" | tar -xz -C "$tmp" --wildcards '*linux/*.zip' \
    || { rm -rf "$tmp"; die "не удалось скачать или распаковать $url"; }
  mkdir -p "$tmp/unpacked"
  find "$tmp" -name '*.zip' | while read -r z; do
    log "Распаковываю $(basename "$z")"
    unzip -q -o "$z" -d "$tmp/unpacked"
  done
  [ -d "$tmp/unpacked/ets" ] && [ -d "$tmp/unpacked/toolchains" ] \
    || { rm -rf "$tmp"; die "в архиве нет ets/ и toolchains/ — это не набор разработчика"; }
  # В tsconfig.json компилятора стоят запятые перед закрывающими скобками.
  # Строгие разборщики JSON (в том числе скрипты проектов) на этом падают — убираем.
  local ts="$tmp/unpacked/ets/build-tools/ets-loader/tsconfig.json"
  if [ -f "$ts" ]; then cp "$ts" "$ts.orig"; perl -0pi -e 's/,(\s*[\]}])/$1/g' "$ts"; fi
  rm -rf "$dest"; mv "$tmp/unpacked" "$dest"; rm -rf "$tmp"
}

full_sdk_url() {  # $1 — выпуск, например 7.0-Release; печатает адрес архива
  local now from body
  now=$(date +%Y%m%d%H%M%S); from=$(date -d '-30 days' +%Y%m%d%H%M%S)
  body='{"pageNum":1,"pageSize":1000,"startTime":"'$from'","endTime":"'$now'","projectName":"openharmony","branch":"OpenHarmony-'$1'","component":"","deviceLevel":"","hardwareBoard":"","buildStatus":"success","buildFailReason":"","testResult":""}'
  curl -fsS -m 90 -H 'Content-Type: application/json' -d "$body" \
       http://dcp.openharmony.cn/api/daily_build/build/tasks \
  | COMP="ohos-sdk-full_$1" node -e '
      let d = ""; process.stdin.on("data", c => d += c).on("end", () => {
        const list = (JSON.parse(d).data || {}).dailyBuildVos || [];
        const hit = list.filter(p => p.component === process.env.COMP && p.obsPath)
                        .sort((a, b) => String(b.buildStartTime).localeCompare(String(a.buildStartTime)))[0];
        if (!hit) process.exit(1);
        console.log("https://cidownload.openharmony.cn/" + hit.obsPath);
      });'
}

if [ "$FULL" = 1 ] && [ -n "$SDK" ] && [ -z "$SDK_DIR" ]; then
  if [ ! -d "$SDK_ROOT/$SDK-full/ets" ] && [ -z "$SDK_URL" ]; then
    log "Ищу последнюю ежедневную сборку полного набора для ветки OpenHarmony-$SDK"
    SDK_URL=$(full_sdk_url "$SDK") \
      || die "за последние 30 дней нет успешной сборки ohos-sdk-full_$SDK (ветка OpenHarmony-$SDK)"
  fi
  SDK=$SDK-full
fi

if [ -n "$SDK_DIR" ]; then
  SDK_PATH=$SDK_DIR
elif [ -n "$SDK" ]; then
  SDK_PATH=$SDK_ROOT/$SDK
  if [ ! -d "$SDK_PATH/ets" ]; then
    mkdir -p "$SDK_ROOT"
    if [ -n "$SDK_URL" ]; then
      fetch_sdk "$SDK_URL" "$SDK_PATH"
    elif [[ "$SDK" == *-Release ]]; then
      fetch_sdk "$SDK_MIRROR/$SDK/ohos-sdk-windows_linux-public.tar.gz" "$SDK_PATH"
    else
      die "набора '$SDK' нет в $SDK_ROOT. Укажите выпуск (например 6.1-Release) или --sdk-url"
    fi
  fi
else
  usage; die "не выбран набор разработчика: нужен --sdk или --sdk-dir"
fi
[ -d "$SDK_PATH/ets" ] && [ -d "$SDK_PATH/toolchains" ] \
  || die "в $SDK_PATH нет ets/ и toolchains/"

# Проекты HarmonyOS ищут набор в $DEVECO_SDK_HOME/default/openharmony/{ets,js,...},
# проекты OpenHarmony — в $OHOS_BASE_SDK_HOME/<версия API>/{ets,js,...}.
# Готовим обе раскладки ссылками на один и тот же набор.
pkg_field() { grep -o "\"$1\"[^,}]*" "$SDK_PATH/ets/oh-uni-package.json" | cut -d'"' -f4 | head -1 || true; }
API=$(pkg_field apiVersion); API=${API%%.*}
FULL=$(pkg_field version)
mkdir -p /tmp/ohsdk/default /tmp/ohsdk-base
ln -sfn "$SDK_PATH" /tmp/ohsdk/default/openharmony
for v in "$API" "$API.0.0" "$(echo "$FULL" | cut -d. -f1-3)"; do
  [ -n "$v" ] && ln -sfn "$SDK_PATH" "/tmp/ohsdk-base/$v"
done
export DEVECO_SDK_HOME=/tmp/ohsdk HM_SDK_HOME=/tmp/ohsdk
export OHOS_BASE_SDK_HOME=/tmp/ohsdk-base OHOS_SDK_PATH=$SDK_PATH

log "Набор: $SDK_PATH (API ${API:-?})"

# -------------------------------------------------------------- ключ ----
if [ -n "$KEY" ]; then
  KEY_DIR=$KEYS_ROOT/$KEY
  [ -d "$KEY_DIR" ] || die "нет каталога ключа $KEY_DIR"
  one() {  # ровно один файл по маскам
    local found=()
    for pat in "$@"; do
      for f in "$KEY_DIR"/$pat; do [ -e "$f" ] && found+=("$f"); done
    done
    [ ${#found[@]} -eq 1 ] || die "в $KEY_DIR должен быть ровно один файл вида: $* (найдено ${#found[@]})"
    echo "${found[0]}"
  }
  KEYSTORE=$(one '*.p12'); CERT=$(one '*.cer' '*.pem'); PROFILE=$(one '*.p7b')
  [ -f "$KEY_DIR/sign.conf" ] || die "нет $KEY_DIR/sign.conf"
  # shellcheck disable=SC1091
  . "$KEY_DIR/sign.conf"
  : "${KEY_ALIAS:?в sign.conf не задан KEY_ALIAS}"
  : "${KEY_PWD:?в sign.conf не задан KEY_PWD}"
  : "${KEYSTORE_PWD:?в sign.conf не задан KEYSTORE_PWD}"
  SIGN_ALG=${SIGN_ALG:-SHA256withECDSA}
  SIGN_TOOL=$SDK_PATH/toolchains/lib/hap-sign-tool.jar
  [ -f "$SIGN_TOOL" ] || die "в наборе нет $SIGN_TOOL"
  log "Ключ: $KEY (псевдоним '$KEY_ALIAS')"
fi

cd "$PROJECT"
[ -n "${OHPM_REGISTRY:-}" ] && ohpm config set registry "$OHPM_REGISTRY"

if [ "$SHELL_ONLY" = 1 ]; then exec bash; fi
[ -f build-profile.json5 ] || die "в $PROJECT нет build-profile.json5 — смонтируйте проект в /project"

# ------------------------------------------------------------ сборка ----
if [ "$INSTALL" = 1 ]; then log "ohpm install"; ohpm install; fi
if [ -n "$PRE_CMD" ]; then log "Перед сборкой: $PRE_CMD"; bash -c "$PRE_CMD"; fi

ARGS=(assembleHap --mode module -p "product=$PRODUCT" -p "build_mode=$MODE" --no-daemon)
[ -n "$MODULE" ] && ARGS+=(-p "module=$MODULE")
[ "$MODE" = release ] && ARGS+=(-p debuggable=false)
log "hvigorw ${ARGS[*]} ${EXTRA[*]:-}"
hvigorw "${ARGS[@]}" "${EXTRA[@]}"

# ----------------------------------------------------------- подпись ----
if [ -n "$KEY" ]; then
  mapfile -t UNSIGNED < <(find . -path '*/build/*/outputs/*' -name '*-unsigned.hap' \
                            -not -path '*/oh_modules/*' -not -path '*/node_modules/*')
  [ ${#UNSIGNED[@]} -gt 0 ] || die "после сборки не найдено ни одного *-unsigned.hap"
  for u in "${UNSIGNED[@]}"; do
    s=${u%-unsigned.hap}-signed.hap
    log "Подписываю $u"
    java -jar "$SIGN_TOOL" sign-app -mode localSign \
      -keyAlias "$KEY_ALIAS" -keyPwd "$KEY_PWD" \
      -keystoreFile "$KEYSTORE" -keystorePwd "$KEYSTORE_PWD" \
      -appCertFile "$CERT" -profileFile "$PROFILE" -signAlg "$SIGN_ALG" \
      -inFile "$u" -outFile "$s"
  done
fi

# --------------------------------------------------------- результат ----
mapfile -t HAPS < <(find . -path '*/build/*/outputs/*' -name '*.hap' \
                      -not -path '*/oh_modules/*' -not -path '*/node_modules/*' | sort)
log "Готовые пакеты:"
printf '    %s\n' "${HAPS[@]}"
if [ -d "$OUT" ]; then
  cp -f "${HAPS[@]}" "$OUT"/
  log "Скопировано в $OUT"
fi
