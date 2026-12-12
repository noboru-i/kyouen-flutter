# MaestroのE2Eスモークテスト

タイトルからステージ作成を開き、盤面の先頭マスをタップして「元に戻す」を操作します。ステージの投稿、ログイン、本番データの検証は行いません。シナリオ本体は `flows/stage-editor.yaml` です。各プラットフォームの入口だけで起動方法・権限を指定します。テストは各ファイルを指定して実行してください（`.maestro` 全体を一括実行しないでください）。

## 準備

- リポジトリルートで `.fvmrc` のFlutter、Java 21、[Maestro CLI](https://docs.maestro.dev/maestro-cli/) 2.12.1を用意し、`maestro --version` で確認します。MacのNix管理環境では `pkgs.maestro` を利用できます。WebはMaestroのChromiumを対象とします。
- iOS・Androidには、検証専用端末と開発・テスト用のFirebase設定を用意します。設定ファイル、端末の状態、テスト対象ビルドを本番と共有しないでください。
- `mise exec -- flutter pub get --enforce-lockfile`、`mise exec -- make gen` を実行します。`mise` を使わない場合は固定したFlutterで `mise exec --` を外します。

## Web（Chromium）

`lib/firebase_options.dart` がない検証環境では、生成前に `cp -n .github/workflows/firebase_options_mock.dart lib/firebase_options.dart` でCI用のモック設定を使用できます。既存の実設定は上書きしません。

```sh
mise exec -- make setup-web
mise exec -- flutter build web --no-tree-shake-icons \
  --dart-define=MAESTRO_TEST=true --dart-define=ENVIRONMENT=dev \
  --dart-define=API_BASE_URL=http://127.0.0.1:9/v2/
python3 -m http.server 8765 --bind 127.0.0.1 --directory build/web
```

別のターミナルから `maestro test --headless .maestro/web.yaml` を実行します。`MAESTRO_TEST=true` はWebビルドでアクセシビリティツリーを初めから公開する指定です。ポップアップがあれば、テストはWebの同意バナーを拒否します。ローカルAPIの指定は本番APIへの接続を避けるためで、バックエンドの応答はこのテストの判定に含めません。

## iOS Simulator

XcodeとSimulatorランタイムを用意し、開発・検証用バンドルIDの `.app` を専用Simulatorにビルド・インストールします。例: `flutter build ios --simulator --debug --no-codesign --dart-define-from-file=.env.dev --dart-define=MAESTRO_TEST=true`。`xcrun simctl list devices booted` で対象を確認します。`MAESTRO_TEST=true` はモバイルの広告同意と通知登録を省きますが、iOSのATT処理は残します。配布用ビルドには指定しないでください。

```sh
xcrun simctl install "$IOS_DEVICE" build/ios/iphonesimulator/Runner.app
maestro --device "$IOS_DEVICE" test -e APP_ID="$IOS_APP_ID" -e ATT_STATE=deny .maestro/ios.yaml
```

`IOS_DEVICE` は検証端末のUDID、`IOS_APP_ID` は実際にインストールしたアプリのバンドルIDです。`ATT_STATE=allow` に変えると許可済み状態で実行できます。このフローではOSの「許可」ボタンを押したことまでは検証しません。

### 初回のATTダイアログを実際に操作する

権限を設定していない**新規の専用Simulator**に同じテスト用アプリをインストールし、その端末のUDIDを `IOS_DEVICE` に指定します。通常の `ios.yaml` をその端末で先に実行しないでください。

```sh
xcrun simctl launch "$IOS_DEVICE" "$IOS_APP_ID"
maestro test --device "$IOS_DEVICE" -e APP_ID="$IOS_APP_ID" .maestro/ios-att.yaml
```

Maestro 2.12.1では `launchApp` がATT権限を事前設定するため、ここでは `simctl` で起動し、Maestroはダイアログの「許可」タップ・消失確認と共通フローだけを実行します。OS側の識別子はiOS 27.2で検証済みです。再実行時は新規端末を使い、普段使いのSimulatorの設定は初期化しないでください。

## Android Emulator

Android SDKと起動済みエミュレーターを用意し、開発・検証用の `google-services.json` と一致するアプリIDでAPKをビルドします。例: `flutter build apk --debug --dart-define-from-file=.env.dev --dart-define=MAESTRO_TEST=true`。

```sh
adb devices
adb -s "$ANDROID_DEVICE" install -r build/app/outputs/flutter-apk/app-debug.apk
maestro --device "$ANDROID_DEVICE" test -e APP_ID="$ANDROID_APP_ID" .maestro/android.yaml
```

`ANDROID_DEVICE` は `adb devices` に出る検証端末のシリアル、`ANDROID_APP_ID` は検証用APKのアプリIDです。AndroidにiOSのATTはないため、ATTの設定は行いません。

## 検証状況

Maestro 2.12.1で、ChromiumとiOS 27.2 Simulatorの共通フロー、およびiOSのATT「許可」タップを確認済みです。Android用フローは追加済みですが、検証環境でAndroid SDKを検出できなかったため、APKのビルドと実行は未確認です。共通フローは操作が通ることを確認するスモークテストで、盤面状態の詳細な判定は行いません。

## シナリオの追加

表示言語や座標に依存しないよう、対象のウィジェットに `Semantics.identifier` または `Text.semanticsIdentifier` を付け、Maestroの `id` で参照します。起動・権限・Web固有の同意は各入口へ、同じ操作は共通フローへ追加してください。