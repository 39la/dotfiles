# GCP

`saqula-479720` の VM / network / API / budget / IAM。

- IAM 部は管理者 credential の default provider。workload 部は operator SA を
  impersonate する `google.operator` alias で実行する。
- operator SA は鍵を持たない。`bootstrap_admin_member` に
  `roles/iam.serviceAccountTokenCreator` を付けて impersonate する。
- runtime SA は Cloud Logging / Cloud Monitoring の write のみ。
- 初回だけ `./bootstrap.sh gcp`（`gcp.env` の project / SA ID を使う）。

## 保留

`default_allow_ssh` に `public-ssh` tag を付ける変更は、VM の Tailscale 再認証が
済むまで保留している。通常の plan ではこの1件だけ差分が出るのが正常。

budget は project 単位で、クレジット適用前の利用額を監視する。通知であり支出停止
ではない。
