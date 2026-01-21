# UI Layout Check Tool

SVG/Figma（設計）と Webページ（URL）を比較し、
UI差分を自動検出するツールです。

## 必要なもの
- WSL環境のNode.js / npm
- Inkscape
- ImageMagick
- Playwright（npmで導入）
- gh（PRコメント用・任意）

※ Git Bash（Windows）で実行する場合は、`C:\Program Files\Inkscape\bin\Inkscape.com` が自動で検出されます。

## セットアップ
```bash
npm install
```

## Windows + Git Bash での補足
- Inkscape は自動検出します（`C:\Program Files\Inkscape\bin\Inkscape.com`）
- ImageMagick は自動検出します（`C:\Program Files\ImageMagick-*/magick.exe`）
- `magick` コマンドが必要なら以下を使うと便利です
```bash
magick(){ "/c/Program Files/ImageMagick-7.1.2-Q16-HDRI/magick.exe" "$@"; }
```

## storageState（ログイン状態）とは
Playwrightでログイン後のセッション情報をJSONに保存したものです。
同じJSONを使うことで、毎回ログインせずにスクリーンショットを取得できます。

## storageState作成
以下のコマンドでブラウザが起動します。手動でログイン後、Enterを押すと保存されます。

```bash
# Webページ用
node ./scripts/create_storage_state.js \
  --url https://example.com/login \
  --out auth/web.json

# Figma用
node ./scripts/create_storage_state.js \
  --url https://www.figma.com/ \
  --out auth/figma.json
```

### ログインできない場合の追加オプション
WSLのChromiumでログインに失敗する場合、Windows側のChromeを使うと改善することがあります。
```bash
node ./scripts/create_storage_state.js \
  --url https://example.com/login \
  --out auth/web.json \
  --browser chrome
```

## 単発実行
### SVGを比較元にする場合
```bash
./scripts/run.sh \
  --svg in/design.svg \
  --url https://example.com \
  --storage-state auth/web.json
```

### Figma（URL）を比較元にする場合
```bash
./scripts/run.sh \
  --design-url "https://www.figma.com/proto/..." \
  --design-storage-state auth/figma.json \
  --url https://example.com \
  --storage-state auth/web.json
```

## 一括実行（YAML）
```bash
./scripts/run.sh --cases cases.yml
```

### cases.yml 例
```yaml
cases:
  - id: lock-reset-svg
    design:
      type: svg
      source: in/01_ロック解除_パスワードリセット.svg
    target:
      url: https://example.com
      storageState: auth/web.json
      viewport:
        width: 1280
        height: 720
      fullPage: false
      waitMs: 2000
  - id: lock-reset-figma
    design:
      type: figma
      source: https://www.figma.com/proto/...
      storageState: auth/figma.json
      viewport:
        width: 1280
        height: 720
      fullPage: false
      waitMs: 2000
    target:
      url: https://example.com
      storageState: auth/web.json
      viewport:
        width: 1280
        height: 720
      fullPage: false
      waitMs: 2000
