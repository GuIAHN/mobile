#!/bin/sh

# Leave ordinary iOS builds alone. Validate only explicit release requests.
[ "${CONFIGURATION:-}" = "Release" ] || exit 0
native_enabled=${META_APP_EVENTS_PROD:-false}
dart_enabled=false
enabled_define=$(printf '%s' 'META_APP_EVENTS_PROD=true' | /usr/bin/base64 | /usr/bin/tr -d '\n')
case ",${DART_DEFINES:-}," in
  *,"${enabled_define}",*) dart_enabled=true ;;
esac

if [ "$native_enabled" != "$dart_enabled" ]; then
  printf '%s\n' 'error: Enable META_APP_EVENTS_PROD=true both in the iOS Meta xcconfig and in Flutter dart defines, or omit both.' >&2
  exit 1
fi

if [ "$native_enabled" = true ]; then
  case "${META_APP_CLIENT_TOKEN:-}" in
    ''|*[!A-Za-z0-9]*)
      printf '%s\n' 'error: Configure the Meta Client Token (not the App Secret) in ios/Flutter/MetaAppEventsSecrets.xcconfig.' >&2
      exit 1 ;;
  esac
  if [ "${META_APP_EVENTS_SWIFT_CONDITION:-}" != META_APP_EVENTS_RELEASE ]; then
    printf '%s\n' 'error: Use MetaAppEventsSecrets.xcconfig.example as the template for the iOS release.' >&2
    exit 1
  fi
fi
