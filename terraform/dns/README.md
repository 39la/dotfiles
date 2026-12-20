# dns

`saqu.la` の通常 DNS record。zone / settings / Email Routing / ruleset / Logpush は
[../cloudflare](../cloudflare) が持つ。

- live の zone に合わせて生成している。`plan` は No changes が正常。
- Email Routing の apex MX / SPF / DMARC / DKIM は `cloudflare_email_routing_dns`
  が管理する。
- Worker 管理の AAAA `100::`（`meta.read_only`）は管理しない。
- state: `dns/terraform.tfstate`。credential は `cloudflare.env`。

```sh
cd terraform
./tofu.sh dns plan
```
