# そっと、リハ

リハビリメニュー、体調、運動、通院記録をユーザーごとに管理する個人用アプリです。以前のTypeScript版（React + Hono）をRailsで書き直したもので、画面と使い方は同じです。

## 構成

- Ruby 3.3 / Rails 8.1 / PostgreSQL 17
- 画面はサーバーで描画し、動きのある部分だけHotwire（Turbo + Stimulus）を使います。Node.jsとビルド作業は不要です
- ログインはIDとパスワード、パスキー（WebAuthn）、GitHub（OmniAuth、任意）

| 画面 | 内容 |
| --- | --- |
| `/calendar` | 日ごとの体調・運動・通院記録 |
| `/plan` | 選択日のリハビリメニュー設定 |
| `/menus` | リハビリメニューの追加・整理 |
| `/trends` | 体調・気分・めまいのグラフ |
| `/visit` | 診察向けの記録要約と受診メモ |

「今日」は常に日本時間で判断します。作りの考え方は[docs/design.md](docs/design.md)にあります。

## 開発

```bash
docker compose up -d db
export DATABASE_URL="postgresql://postgres:postgres@localhost:5432/sotto_reha_development"
bundle install
bin/rails db:prepare
bin/rails users:invite   # 最初のユーザーを作るリンクを表示
bin/rails server
```

<http://localhost:3000> を開きます。初期メニューはユーザーと一緒に作られます。

## 環境変数

| 名前 | 内容 |
| --- | --- |
| `DATABASE_URL` | PostgreSQLの接続URL |
| `SECRET_KEY_BASE` | Cookieの署名・暗号化用。`bin/rails secret`で作ります（本番で必須） |
| `SITE_URL` | 公開URL（例: `https://reha.example.com`）。このドメイン以外へのアクセスを拒否し、パスキーもこのドメインに結びつきます |
| `AUTH_GITHUB_ID` / `AUTH_GITHUB_SECRET` | GitHub OAuth Appの値。設定したときだけ、GitHubログインのボタンが出ます |
| `AUTH_ALLOWED_GITHUB_LOGIN` | ログインを許可するGitHubユーザー名。カンマ区切りで複数指定できます。未設定なら全員拒否します |

GitHub OAuth AppのCallback URLは`<公開URL>/auth/github/callback`です。TypeScript版とは違うので、併用中はOAuth Appを分けてください。

## IDとパスワード

だれでも登録できる画面はありません。招待リンクを受け取った人が、自分でIDとパスワードを決めます。

```bash
SITE_URL=https://<公開URL> SECRET_KEY_BASE=<本番の値> RAILS_ENV=production bin/rails users:invite
SITE_URL=... SECRET_KEY_BASE=... RAILS_ENV=production LOGIN_ID=taro bin/rails users:reset
```

- `users:invite`は新しいユーザー用、`users:reset`はパスワードを忘れた人用です。どちらもデータベースにはつなぎません
- リンクは24時間以内に1回だけ使えます。リンクを知っている人はだれでも使えるので、本人にだけ渡してください
- 5回続けて間違えると、そのIDは15分間パスワードでログインできません
- ログイン後は、右上のメニューからIDとパスワードを変更できます。変更すると、ほかの端末はログアウトされます

## パスキー

ログインしたあと、スマートフォンでは右上のメニューに「パスキーを設定」が表示されます。パスキーはドメインに結びつき、TypeScript版で登録したものは引き継がれないため、登録し直してください。

## テスト

```bash
bin/rails test          # 計算、保存、ログイン制限、データ移行
bin/rails test:system   # ブラウザーでの操作（Chromeが必要。場所はBROWSER_PATHで指定可）
bin/rubocop && bin/brakeman && bin/bundler-audit
```

テストを動かすシェルでは`DATABASE_URL`を外すか、テスト用のデータベースを指定してください。

## 公開

Vercel（コンテナ実行、ベータ版）とNeonで動かします。`vercel.json`の`regions`は、データベースと同じ場所にしてください。`main`に入った変更は自動で公開されます。

`Dockerfile`はほかの公開先でもそのまま動かせます。待ち受けポートは`PORT`（未指定なら80）です。起動時にデータベースの更新も行います。

## TypeScript版からの移行

移行元のデータベースは読み取るだけで、変更しません。メニュー、日ごとの記録、受診メモをGitHubアカウントごとに写します。

1. 新しい空のデータベースで、このアプリを公開する
2. TypeScript版の利用を止める（止めたあとに書いた記録は移りません）
3. 新しい`DATABASE_URL`を設定したシェルで実行する

   ```bash
   LEGACY_DATABASE_URL="<移行元のURL>" bin/rails legacy:import
   ```

4. 表示された件数と画面を確認し、パスキーを登録し直す

移行先はGitHubアカウントで決まります。IDとパスワードで使うユーザーへ移すときは、`ACCOUNTS="<GitHubのユーザー番号>:<ID>"`を付けます（複数はカンマ区切り）。番号は`https://api.github.com/users/<ユーザー名>`の`id`です。

すでにこのアプリで記録を付けたユーザーは上書きせずスキップします。置き換えてよい場合だけ`OVERWRITE=1`を付けます。途中で失敗した場合は何も書き込まれません。
