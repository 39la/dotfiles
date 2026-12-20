# AWS

IAM Identity Center の permission set、runtime boundary、account assignment。

- Identity Center の有効化と identity source は stage 0 の手作業。
- provider は SSO `aws-admin`（`PersonalAdmin`）。backend は `~/.aws-tofu` の
  `tofu-backend` profile。
- `DotfilesIamTerraform` は `dotfiles-*` の IAM だけを変更できる。runtime boundary の
  作成・版変更は Deny し、user には固定 boundary だけを付けられる。boundary の
  削除は許可しない。
- `ObservabilityTerraform` は assignment のみで権限を持たない。

```sh
cd terraform
./bootstrap.sh aws --check
./tofu.sh aws plan
```
