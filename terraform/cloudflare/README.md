# Cloudflare

`saqu.la` の zone、settings、Email Routing、ruleset、DNSSEC、Universal SSL、
Bot Management、Logpush。DNS record は [../dns](../dns) が持つ。

token は `cloudflare.env` の `TF_VAR_api_token`（zone-scoped、`cloudflare` と
`dns` で共有）。state は `cloudflare/terraform.tfstate`。

## 注意点

- apex の Email Routing DNS（MX / SPF / DMARC / DKIM）は
  `cloudflare_email_routing_dns` が管理する。plain な `cloudflare_dns_record` と
  重複させない。
- Logpush はアカウント側で機能を有効化するまで作成できない。R2 の secret を
  含む `logpush_destination_conf` が空のときは job を作らない。
- DNSSEC の DS は registrar 側。Cloudflare 側だけを宣言する。
- managed ruleset は Cloudflare 運用のため import しない。
- Email Routing の rule で name が無いものは `name = ""` を明示する。
- `proxy_read_timeout` は API が文字列を返す。

## コマンド

```sh
cd terraform
./tofu.sh cloudflare plan
./tofu.sh cloudflare apply
```
