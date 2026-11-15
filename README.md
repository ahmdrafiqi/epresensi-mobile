# e_presensimobile

## Getting Started

This project is a Flutter application.

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

## Android release signing

Android release builds require a production keystore and a local
`android/key.properties` file with these properties:

```properties
storePassword=<keystore-password>
keyPassword=<key-password>
keyAlias=<key-alias>
storeFile=<path-relative-to-android-app-module>
```

For example, `storeFile=upload-keystore.jks` points to
`android/app/upload-keystore.jks`. Keep `key.properties` and the keystore out of
version control. Release APK and app bundle builds fail if signing properties or
the keystore are missing. Debug builds do not require a release keystore.
