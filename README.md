# nukadoko-app（ぬか床手帖）

ぬか床の手入れと、漬け込み中の食材を管理するスマホアプリ（Flutter製、Android / iOS）。
元の案は [app-portfolio の Issue #1](https://github.com/iq3-run/app-portfolio/issues/1)。

## 機能

- **ぬか床**: かき混ぜ・ぬか・塩・薬味を日時、量、メモつきで記録し、経過日数と次の目安を表示する
- **漬け込み**: 漬けているものの経過時間、食べごろまでの残り時間、漬かりすぎの注意を表示する
- **食材ガイド**: 17種類の旬、下ごしらえ、漬け時間の目安。そのまま漬け込みを始められる
- **通知**: 手入れの時期（指定時刻に1日1回まで）と食べごろを知らせる
- **設定**: 置き場所（常温 / 冷蔵庫）、手入れの間隔、通知の有無と時刻

データは端末内だけに保存し、外部には送信しない。

## 仕様上の決めごと

- ぬか・塩・薬味を足した記録は、かき混ぜも兼ねたものとして数える。
- かき混ぜの通知は記録するまで毎日続く。ほかの手入れは目安の日に1回だけ知らせ、以後はかき混ぜの通知に併記する。
- 通知は30日先まで予約し、アプリを開くたびに延長する。iOSの上限（64件）を超えないよう60件で打ち切る。
- 数分の遅れは問題にならないため、Androidの「正確なアラーム」権限は要求しない。
- 食材ガイドの時間は一般的な目安で、実測値ではない。
- 保存データを読めない場合は、上書きで失わないよう保存も止める。

## 開発

```bash
flutter pub get
flutter run
```

変更したら次を通す。

```bash
dart format .
flutter analyze
flutter test
```

`main` と `claude/**` へのpushおよびPRでCIが動き、デバッグ版APKがActionsの成果物に7日間残る。
iOSビルドはmacOSランナーの消費が大きいため、Actionsから手動で実行する。

## 構成

```text
lib/
  core/              # 永続化、時計、書式、共通UI
  features/
    bed/             # ぬか床の記録と手入れ時期の計算
    pickles/         # 漬け込み中・取り出し済みの食材
    guide/           # 食材データと一覧
    settings/
    notifications/   # reminder_plan.dart が予定を計算し、service が端末に登録する
```

状態管理は Riverpod、永続化は shared_preferences（JSON）、通知は flutter_local_notifications を使う。
