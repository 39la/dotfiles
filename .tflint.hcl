# tflint 最小設定: 組み込みの terraform ルールセットのみを使う。
config {
  call_module_type = "none"
}

rule "terraform_required_version" {
  enabled = false
}

rule "terraform_required_providers" {
  enabled = false
}
