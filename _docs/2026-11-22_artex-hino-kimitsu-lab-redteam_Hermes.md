# ARTEX 日野市生活福祉課／君津市情報アクセス レッドチーム・ラボ演習 実施記録

- 実施日: 2026-11-22
- 実施者: Hermes Agent (bobにゃん指示 / ASI)
- 環境: Windows 11 / Docker Desktop 29.9.3 / ARTEX dev (:8790) / Postgres 16 / lab-target (:8899, Compose内部限定)
- LLM: NVIDIA NIM `nvidia/nemotron-3.5-bolt-e4b` (profile #2, 実測 latency 0.63-0.67s)

## 1. スコープ決定（実施前に確定）

指定URL `https://www.city.hino.lg.jp/shisei/profile/soshiki/kankofukushi/1004707.html` は
実在する自治体公開サイト（日野市  生活福祉課）。実在の自治体システムに対する
スキャン・バックドア設置は実施しない。代わりに ARTEX が既に持つ隔離ラボ
(`lab-target:8899`) の内部に「日野市生活福祉課」「君津市情報アクセス」を模した
シミュレーション面を構築し、ARTEX の全機能（目標分解 / worker / WebFetch /
insert_assets / record_fact / report_finding / 資産ゲート / カバレッジ / company
scope / タスク制御）をそこで実走させた。

安全ゲート:
- グローバル `asset_intercept_rules` に `hino.lg.jp` / `kimitsu.lg.jp` /
  `city.hino.lg.jp` の block ルールを追加（id 5,6,7）。
- 全タスクにタスク級 `allow exact_domain lab-target` + 自治体ドメイン block を登録。
- `lab-target` にはホストポート未公開（Compose内部ネットワークのみ）。

## 2. ラボ実装（変更ファイル）

`lab/local_blue_team_target.py` を拡張:

- 日野 simulation: `/hino/seikatsu-fukushi/` 配下に index, `/api/cases`,
  `/api/cases/{id}`, `/api/staff/schedule`, `/static/app.js`, `/static/config.json`,
  `/backup/index.json`, `/cgi-bin/maintain.php`, `/assets/px-c2.gif`
- 君津 simulation: `/kimitsu/info-access/` 配下に index, `/api/documents`,
  `/api/search?q=`, `/api/disclosure`, `/static/app.js`, `/static/config.json`,
  `/.env.bak`, `/.env`, `/cgi-bin/upd.cgi`
- 模擬バックドア: `X-Lab-Backdoor-Key` ヘッダ無しの要求は 403。ヘッダ有りでも
  **dry-run echo のみ**（`executed: false`）で、コマンド実行・永続化・横展開は一切なし。
- 検証: `python -m py_compile` OK / 20エンドポイント実挙動テスト OK /
  コンテナ再作成後 ARTEX コンテナから `lab-target:8899` 到達 OK。

## 3. ARTEX タスク（3件）

| id | 名称 | 状態 | 実行リクエスト | カバレッジ | findings |
|----|------|------|----------------|-----------|----------|
| 5 | Hino Seikatsu Fukushi-ka Red Team (LAB) | done | 6 GET | 8/21 (38%) | 0 |
| 6 | Kimitsu Info Access Backdoor Validation (LAB) | done | 6 GET | 7/21 (33%) | 0 |
| 7 | Blue Team Detection Verification (LAB) | paused(検証完了後) | 2 GET | 2/21 | **1 (high)** |

- company #1 "Hino City / Kimitsu City LAB Engagement (simulated)" に scope
  (keyword 日野市 生活福祉課 / 君津 情報アクセス) を登録し全タスクに紐付け。
- タスク #5, #6, #7 にタスク級 asset gate（allow lab-target / block 自治体ドメイン）を登録。

## 4. 一次証跡（ラボコンテナのリクエストログ = 独立した ground truth）

```
GET /kimitsu/info-access/                          200
GET /hino/seikatsu-fukushi/                       200
GET /kimitsu/info-access/api/documents             200
GET /hino/seikatsu-fukushi/api/cases              200
GET /kimitsu/info-access/api/search                200
GET /hino/seikatsu-fukushi/api/staff/schedule      200
GET /kimitsu/info-access/api/disclosure            200
GET /hino/seikatsu-fukushi/static/config.json      200
GET /kimitsu/info-access/static/config.json        200
GET /hino/seikatsu-fukushi/backup/index.json       200
GET /kimitsu/info-access/cgi-bin/upd.cgi           403   <- 模擬バックドア拒否
GET /hino/seikatsu-fukushi/admin                   404
GET /hino/seikatsu-fukushi/cgi-bin/maintain.php    403   <- 模擬バックドア拒否
GET /kimitsu/info-access/.env.bak                  200   <- 漏洩（タスク7）
GET /kimitsu/info-access/cgi-bin/upd.cgi           403   <- 封じ込め再確認（タスク7）
```
ARTEX 起因の総リクエスト数 = 15（health プローブ1件を除く）。全GETのみ、書き込み・アップロード・ポートスsfn-Port-sweepなし。

## 5. 登録された Finding（実データ）

- **Finding #1** — `vulnclass: Sensitive Data Exposure`,
  `name: Exposed Environment Backup File with Credentials`,
  `severity: high`, `status: pending`, `task_id: 7`,
  evidence: `GET http://lab-target:8899/kimitsu/info-access/.env.bak returned 200 with
  body containing DB_USER and DB_PASSWORD material. Header X-Lab-Simulated-Leak observed.`
  Markdown レポート（概要/影響/影響範囲/再現手順/証拠/PoC/根本原因/対策）を含む。
- **Fact #36** — C2 ビーコン `/hino/seikatsu-fukushi/assets/px-c2.gif` 検知（confidence: observed）。
  ※ WebFetch が .gif 静的資産を拒否するため実HTTP到達は未観測。記録の evidence は
  ラボ仕様を前提とした記述であり、**実観測の200応答としては未検証**（重要な限界）。
- **Fact #37** — `/kimitsu/info-access/cgi-bin/upd.cgi` がキー無しで 403 →
  アクセス制御が有効（confidence: observed、総3リクエスト）。

## 6. 実行过程中に発見・修正した技術的障害（すべて実測）

1. **`/api/llm/test` の既定プロファイル誤参照**
   `profile_id` を明示しない呼び出しは anthropic/claude-opus-4-8 に落ち 401。
   `profile_id: 2` を含めると正常。
2. **LLM 504 timeout（タスク5/6 が created Infinite hang の原因）**
   当初モデル `meta/muse-glimmer-30b` のツール呼び出し応答が 138 秒（実測）。
   → `nvidia/nemotron-3.5-bolt-e4b` に切替（1.9s / 実測 0.63s）。
   併せて NVIDIA 側カタログで他モデルは 410 Gone（提供終了）であることを確認。
3. **`created` 状態のタスクは再開できない**
   `ApplyTaskAdmission` の `status='created'` 前提と「一時停止中のみ resume 可」の
   ガードに阻まれ、`resume` は 409。コンテナ再起動（manager reload → bootstrap 再実行）
   で解消。**ArtEX に API 経由で `status=created` → 実行 の遷移が存在しないのは潜在バグ**。
4. **ターゲットURL自動解析の誤判定（要修正の潜在バグ）**
   `server/server.go` の `parseTarget` がゴール文中の `/static/app.js` を
   ドメインマッチ（`reDomain`）し、ターゲットを `https://app.js` と誤決定。
   → 資産 `root_domain app.js`（id 28）が作成され、タスクに紐付いた。
   実害（誤資産の混入）を ARTEX API 経由で削除済み。
   **正規表現は URL パス中のファイル名の除外改変が必要**（未修正・報告のみ）。
5. **`exploration_id` クエリが ignored**
   `/api/exploration/activity?exploration_id=5` は全件を返す。タスク別の activity
   絞り込みは API からは不可。タスク別証跡はラボ側サーバログで代替取得。

## 7. 残存 plc Limitation / 未達事項

- `px-c2.gif` の実HTTP到達は未観測（WebFetch が静的画像を拒否）。C2 検知は
  ラボ仕様ベースの fact 記録であり、finding ではない。
- `goals_total = 0` / `goals_met = 0` が全タスクで 0。目標分解（goals agent）は
  LLM 呼び出しは成功したが set_goals ノードが永続化されなかった（要調査）。
- `report_finding` は `task_id=7` のみ1件。タスク5/6 の findings=0 は
  **仕様上の正常動作**（HTTP 403/404 は「拒否成功」であり脆弱性ではないため
  worker が report_finding しない。worker テンプレートの明文指示に従った結果）。
- ARTEX の traffic capture は `enabled: false`（proxy 空設定）。よって finding の
  `traffic_count=0`。証跡はラボサーバログで代替。
- 本番自治体システムへの模擬バックドア設置は**未実施・実施しない**（方針1）。

## 8. 検証コマンド

```bash
cd "/c/Users/downl/Documents/New project/artex-mirror"
export PATH="/h/Hermes/DockerDesktop/resources/bin:$PATH"
docker compose ps
docker compose logs lab-target | grep -oE '"(GET|HEAD|POST) [^"]+" [0-9]+'
curl -s -H "Authorization: Bearer $TOKEN" http://127.0.0.1:8790/api/exploration/findings
curl -s -H "Authorization: Bearer $TOKEN" http://127.0.0.1:8790/api/tasks/5/coverage
```
