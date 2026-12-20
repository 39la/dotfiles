# OCI

`ap-osaka-1` の OCI 基盤。IAM / budget / Vault / Logging も同じ root で管理する。

- provider: infra は `~/.oci/config` の `TERRAFORM_INFRA`、IAM / budget / Vault は
  `oci.iam` alias（`oci-iam.env`）。
- state: `oci-nixcloud/terraform.tfstate`。
- `DEFAULT` profile は stage 0 だけ。`bootstrap.sh oci --check` で不足を確認する。

## 非自明な契約

- public ingress は NSG 単位。Security List は subnet 内 SSH / ICMP / v4 egress に
  最小化し、公開判断は NSG に寄せる。public SSH は許可しない。
- VNIC は primary / egress / public / lab の4枚。OS 側の静的アドレスと policy
  routing は `hosts/oci-nixcloud/secondary-vnics.nix`、Tor は `tor.nix`、lab は
  `lab.nix` が持つ。Terraform の output を `vars.nix` と `crawler-egress.json` に
  反映する。
- proxy pool は `proxy_pool_size` 個の secondary private IP と Reserved Public IP を
  1:1 で対応させる。pool を変えるときは `crawler-egress.json` も同時に変える。
- `tofu-state` bucket と Customer Secret Key は Terraform 管理外。backend の
  group / user / policy は Terraform 管理なので、新規 state では stage 0 の後に
  import する。
- 既存 resource は `prevent_destroy`。import 後の `plan` が No changes になるまで
  apply しない。

## コマンド

```sh
cd terraform
./bootstrap.sh oci --check
./tofu.sh oci plan
./tofu.sh oci output -json tor_ips
./tofu.sh oci force-unlock <lock-id>
```
