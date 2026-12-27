# Kyouen Flutter

「詰め共円」パズルゲームのFlutterアプリケーションです。

## プロジェクト概要

このアプリは、石を配置して特定の幾何学的配置（共円）を達成するパズルゲームです。

## 開発環境のセットアップ

詳細な開発コマンドやアーキテクチャについては、[CLAUDE.md](./CLAUDE.md)を参照してください。

### Flutter SDK

ローカル開発とGitHub Actions（CI・配布）で使うFlutter SDKのバージョンは [`.fvmrc`](./.fvmrc) で指定します。Flutterを更新するときは、このファイルのバージョンを変更してください。

miseを使う場合は、リポジトリのルートで次を実行してください。すでにFlutterのバージョンファイルを有効にしていれば、最初の行は不要です。

```bash
mise settings add idiomatic_version_file_enable_tools flutter
mise install flutter
mise exec -- flutter --version
```

Flutter 3.50.4にはDart 3.14.4が同梱されています。`pubspec.yaml` のDart下限はアプリの言語バージョンを指定するもので、ロック済みの依存関係にはDart 3.14以上が必要です。

### iOS Simulatorでのビルド

XcodeとiOS Simulatorのランタイムを用意し、開発用のFirebase設定（`lib/firebase_options.dart` と `.env.dev` の `IOS_BUNDLE_ID` に対応する `ios/Runner/GoogleService-Info.plist`）を配置します。CI用のDartモックだけではiOSのビルドに必要なplistは生成されません。設定ファイルはコミットしないでください。

```sh
mise exec -- flutter pub get --enforce-lockfile
mise exec -- make gen
mise exec -- flutter build ios --simulator --debug --dart-define-from-file=.env.dev
```

SimulatorではCrashlyticsのシンボル送信をスキップします。実機・配布用のビルドには従来どおりFlutterFire CLIが必要です。

### Claude Code スキルのセットアップ

以下のスキルはgitignore対象のため、別PCでセットアップする際は個別にインストールが必要です。

```bash
# HyperFrames — 動画コンポジション作成スキル
gh skill install heygen-com/hyperframes --agent claude-code --allow-hidden-dirs
```

- **hyperframes**: HyperFrames による動画コンポジション・レンダリングスキル（`kyouen-app-intro/` の紹介動画制作で使用）
- **playwright-cli**: ブラウザ自動操作スキル

### クイックスタート

```bash
# 開発環境での実行
./scripts/run_dev.sh

# 本番環境での実行
./scripts/run_prod.sh

# Web用ビルド
flutter build web --dart-define-from-file=.env.prod
```

### Web対応

このアプリはFlutter webでも動作します。Web用のビルドには以下の追加設定が必要です：

```bash
# sqflite web用セットアップ（初回のみ）
dart run sqflite_common_ffi_web:setup

# Web用ビルド
flutter build web --no-tree-shake-icons
```

## 技術スタック

- **フレームワーク**: Flutter (Mobile & Web対応)
- **状態管理**: Riverpod
- **API通信**: Chopper + HTTP
- **ローカルDB**: sqflite (Mobile), sqflite_common_ffi_web (Web)
- **バックエンド**: Firebase (Auth, Analytics, Crashlytics)
- **アーキテクチャ**: Feature-based architecture with Clean Architecture, SQLite-first data management
- **CI/CD**: GitHub Actions

## 主要機能

### パズルゲーム
- 石を配置して共円（円上に点が配置される状態）を達成するパズル
- ステージクリア機能とクリア状況の視覚的表示
- オフライン対応のステージデータ管理

### データ管理
- **SQLite-first アーキテクチャ**: API データを SQLite に自動保存し、以降のアクセスはローカル DB から読み取り
- **クリア状況追跡**: SQLite ベースでクリア済みステージを管理
- **オフライン対応**: 一度取得したステージデータはオフラインでもアクセス可能

### UI/UX
- レスポンシブデザイン対応
- モダンなマテリアルデザインとグラデーション

## コントリビューション

開発に関する詳細な情報は [CLAUDE.md](./CLAUDE.md) を参照してください。
