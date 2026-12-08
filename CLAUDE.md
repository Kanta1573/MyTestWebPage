# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

このファイルは、Claude（Claude Code など）がこのリポジトリで作業するときの指針です。
作業を始める前に必ず読み、ここに書かれたルールに従ってください。

---

## 1. プロジェクト概要

- **プロジェクト名 / ソリューション名:** `MyTestWebPage`
- **目的:** 新規Webページ（Webサイト）を作成する
- **IDE:** Visual Studio Community（2022 以降。2026 推奨）
- **フレームワーク:** ASP.NET Core（Razor Pages）
- **ターゲット:** .NET 10（LTS）
- **言語:** C#（バックエンド）、HTML / CSS / JavaScript（フロントエンド）

> フレームワークやバージョンを変更する場合は、このファイルも更新すること。

---

## 2. プロジェクトの新規作成手順

### Visual Studio Community で作成する場合
1. Visual Studio を起動 →「新しいプロジェクトの作成」
2. テンプレート「**ASP.NET Core Web アプリ（Razor Pages）**」を選択
3. プロジェクト名: `MyTestWebPage`
4. 「ソリューションとプロジェクトを同じディレクトリに配置する」は**オフ**
5. フレームワーク: **.NET 10.0（長期的なサポート）**
6. 認証の種類: なし ／「HTTPS 用の構成」: オン
7. 「作成」をクリック

### コマンドラインで作成する場合（同じ構成）
```bash
dotnet new sln -n MyTestWebPage --format slnx
dotnet new webapp -n MyTestWebPage -o Src/MyTestWebPage -f net10.0
dotnet sln MyTestWebPage.slnx add Src/MyTestWebPage/MyTestWebPage.csproj
```
作成後、`MyTestWebPage.slnx` を Visual Studio で開けば、そのまま編集・実行できる。

---

## 3. フォルダー構成

```
MyTestWebPage/
├─ CLAUDE.md
├─ MyTestWebPage.slnx
├─ .gitignore                  # Visual Studio 用（dotnet new gitignore）
└─ Src/                       # 大文字 S（.slnx の参照パスと一致させる）
   └─ MyTestWebPage/
      ├─ MyTestWebPage.csproj
      ├─ Program.cs            # エントリポイント・ミドルウェア設定
      ├─ appsettings.json
      ├─ Properties/
      │  └─ launchSettings.json
      ├─ Pages/                # Razor Pages（.cshtml + .cshtml.cs）
      │  ├─ Shared/
      │  │  └─ _Layout.cshtml  # 共通レイアウト（ヘッダー・フッター）
      │  ├─ Index.cshtml
      │  └─ Privacy.cshtml
      └─ wwwroot/              # 静的ファイル
         ├─ css/site.css
         ├─ js/site.js
         ├─ images/
         └─ lib/               # Bootstrap・jQuery（テンプレート同梱）
```

- 新しいページは `Pages/` に `ページ名.cshtml` と `ページ名.cshtml.cs` のペアで追加する。
- 画像・CSS・JS は必ず `wwwroot/` 配下に置く。
- 全ページ共通の要素（ナビゲーション等）は `_Layout.cshtml` で管理する。

---

## 4. よく使うコマンド

| 目的 | コマンド | Visual Studio での操作 |
|---|---|---|
| ビルド | `dotnet build` | Ctrl + Shift + B |
| 実行（デバッグ） | `dotnet run --project Src/MyTestWebPage --launch-profile https` | F5 |
| 実行（デバッグなし） | 同上 | Ctrl + F5 |
| ホットリロード付き実行 | `dotnet watch --project Src/MyTestWebPage` | 🔥 ボタン |
| 発行 | `dotnet publish -c Release` | 右クリック →「発行」 |
| フォーマット | `dotnet format` | Ctrl + K, Ctrl + D |
| フォーマット確認（Lint 相当） | `dotnet format --verify-no-changes` | — |

- ローカル URL（`Properties/launchSettings.json`）: `https` プロファイル = `https://localhost:7250`、`http` プロファイル = `http://localhost:5004`
- **テストプロジェクトは存在しない**（`dotnet test` の対象なし）。動作確認はビルド＋実行して目視で行う。
- 専用の Lint ツールは未導入。`dotnet format --verify-no-changes` とビルド警告ゼロをチェック基準とする。

## 4.1 アーキテクチャ上の要点（複数ファイルにまたがる仕組み）

- **CSS 分離のバンドル:** `Pages/**/ページ名.cshtml.css` はビルド時に `MyTestWebPage.styles.css` へ自動バンドルされ、`_Layout.cshtml` が既にこれを読み込んでいる。ページ固有 CSS を追加しても `<link>` の追加は不要。
- **静的ファイル配信:** `Program.cs` の `app.MapStaticAssets()` と `MapRazorPages().WithStaticAssets()` で `wwwroot/` を配信する（従来の `UseStaticFiles` ではない）。
- **ページ固有スクリプト:** 各ページで `@section Scripts { <script src="~/js/xxx.js"></script> }` を定義すると、`_Layout.cshtml` の `RenderSectionAsync("Scripts", required: false)` により jQuery → Bootstrap → `site.js` の後に出力される。
- **レイアウト適用:** `Pages/_ViewStart.cshtml` で全ページに `_Layout` が適用され、`Pages/_ViewImports.cshtml` でタグヘルパーと名前空間が共通化されている。
- **エラー処理:** 非 Development 環境では `UseExceptionHandler("/Error")` → `Pages/Error.cshtml`、および HSTS が有効。

---

## 5. コーディング規約

### C#
- Nullable 参照型と暗黙的 using は**有効**のまま使う（テンプレート既定）。
- 命名: クラス・メソッド・プロパティは `PascalCase`、ローカル変数・引数は `camelCase`、private フィールドは `_camelCase`。
- 名前空間はファイルスコープ（`namespace MyTestWebPage.Pages;`）。
- ページのロジックは PageModel（`.cshtml.cs`）に書き、`.cshtml` には表示に必要な最小限のコードだけ置く。
- ビルド警告はゼロを保つ。

### HTML / Razor
- セマンティックな要素（`header`, `nav`, `main`, `section`, `footer`）を使う。
- `<html lang="ja">` を指定する。
- すべての `img` に `alt` を付ける。リンクには `asp-page` タグヘルパーを使い、URL を直書きしない。
- ユーザー入力は Razor の自動エンコードに任せ、`Html.Raw` は使わない。

### CSS / JavaScript
- スタイルは `wwwroot/css/site.css`（ページ固有なら `ページ名.cshtml.css` の CSS 分離）に書く。インライン style は避ける。
- レスポンシブ対応（スマホ幅 375px でも崩れないこと）。Bootstrap のグリッドを優先して使う。
- JS は `wwwroot/js/` に置き、各ページの `@section Scripts` から読み込む（`_Layout.cshtml` が `RenderSectionAsync("Scripts")` で出力する）。ES2020 以降の素の JS を基本とし、ライブラリ追加は事前に相談する。

### 文字コード・改行
- ファイルは **UTF-8（BOM 付き可）**、改行は **CRLF**（Visual Studio 既定）で統一する。
- 日本語テキストが文字化けしていないか、編集後に確認する。

---

## 6. Claude への作業ルール

1. **小さく変更する。** 1 回の作業は 1 つの目的に絞り、関係ないファイルは触らない。
2. **変更後は必ず `dotnet build` を実行し、エラー・警告がないことを確認する。**
3. ページを追加・変更したら、`dotnet run` で起動して表示とリンク切れを確認する。
4. `.sln` / `.csproj` / `launchSettings.json` を変更するときは、理由を説明してから行う。
5. NuGet パッケージ・外部ライブラリを追加する前に、ユーザーの確認を取る。
6. `bin/`, `obj/`, `.vs/` は編集・コミットしない。
7. パスワード、API キー、接続文字列などの秘密情報をコードや `appsettings.json` に書かない（開発時は `dotnet user-secrets` を使う）。
8. 不明点や設計の選択肢がある場合は、勝手に決めず質問する。
9. 作業の最後に「何を変更したか」「確認方法」を簡潔に報告する。

---

## 7. 実装タスク

### タスク 1：トップページに見出し文字列を追加する
- **表示する文字列:** `Welcom Takezo Page`（表記はこのとおり。変更しないこと）
- **追加する場所:** `Pages/Index.cshtml`（トップページ）の、テンプレート既定の見出しと置き換える
- **要素:** `<h1>`（ページのメイン見出し）
- **フォント:** 大きめ。目安は `font-size: 3rem;`（スマホ幅では `2rem` 程度に縮める）、太字
- **色:** 青（`color: #0d6efd;`、Bootstrap の青と同じ）
- **スタイルの書き場所:** `Pages/Index.cshtml.css`（CSS 分離）にクラス `.welcome-title` を定義して適用する。インライン style は使わない

実装例：
```html
<!-- Pages/Index.cshtml -->
<div class="text-center">
    <h1 class="welcome-title">Welcom Takezo Page</h1>
</div>
```
```css
/* Pages/Index.cshtml.css */
.welcome-title {
    font-size: 3rem;
    font-weight: 700;
    color: #0d6efd;
}

@media (max-width: 576px) {
    .welcome-title {
        font-size: 2rem;
    }
}
```

**確認:** F5 で実行し、トップページに青い大きな文字で「Welcom Takezo Page」と表示されること。

---

## 8. 完了の定義（Definition of Done）

- [ ] `dotnet build` が警告・エラーなしで成功する
- [ ] Visual Studio で F5 実行し、対象ページが正しく表示される
- [ ] PC 幅とスマホ幅の両方でレイアウトが崩れない
- [ ] ナビゲーションから全ページへ遷移でき、リンク切れがない
- [ ] ブラウザーの開発者ツールのコンソールにエラーが出ていない
