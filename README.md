# 文字オセロ

6×6 盤でひらがなを置き、横・縦の **2〜4文字の語** を作って相手の駒をひっくり返すボードゲームです。  
オセロ × もじぴったん風のルールを、Godot 4.6 で実装しています。

## 遊び方

1. **2人対戦** または **CPU対戦** を選ぶ（くろ = プレイヤー）
2. 右の手札から文字を1つ選び、空マスに置く
3. 置いたマスを通る横・縦の連続文字で語が成立すると、**その語に含まれる相手の駒だけ**反転
4. 置けないときは **パス**（連続2回パスまたは盤面が埋まると終了）
5. 終了時、多くの駒を持った側の勝ち

## 操作

| 操作 | 内容 |
|------|------|
| 左クリック | 盤面に駒を置く |
| 手札ボタン | 使う文字を選択 |
| パス | 手札未選択時にターンをスキップ |
| Esc | ヘルプを開く / パネルを閉じる |

## 必要環境

- [Godot Engine 4.6](https://godotengine.org/) 以降（GL Compatibility）

## 起動方法

1. Godot で `project.godot` を開く
2. F5 または「実行」で `main.tscn` を起動

## 辞書

- 登録語: `data/words.txt`（594語・2〜4文字ひらがな）
- ゲーム内の「辞書」ボタンで一覧確認
- 語数を増やす場合:

```bash
python tools/rebuild_words.py
```

`tools/rebuild_words.py` の `REAL_TWO` / `THREE_CHAR` / `FOUR_CHAR` を編集してから実行してください。

## プロジェクト構成

```
文字オセロ/
├── main.tscn          # メインシーン
├── data/words.txt     # ひらがな辞書
├── fonts/             # Zen Maru Gothic
└── scripts/
    ├── board.gd       # ゲーム本体・UI・3D盤面
    ├── word_dictionary.gd
    ├── cpu_ai.gd
    └── game_audio.gd
```

## ライセンス

フォント [Zen Maru Gothic](https://fonts.google.com/specimen/Zen+Maru+Gothic) は各自のライセンスに従ってください。  
ゲームコード・辞書データは MIT License（このリポジトリに同梱）とします。
