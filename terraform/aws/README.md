# AWS

IAM Identity Center の permission set、runtime boundary、account assignment。

- Identity Center の有効化と identity source は stage 0 の手作業。
- provider は SSO `aws-admin`（`PersonalAdmin`）。backend は `~/.aws-tofu` の
  `tofu-backend` profile。
- `DotfilesIamTerraform` は `dotfiles-*` の IAM だけを変更できる。boundary policy の
  作成・版変更は Deny し、付与だけ許可する。
- `ObservabilityTerraform` は assignment のみで権限を持たない。

```sh
cd terraform
./bootstrap.sh aws --check
./tofu.sh aws plan
```
