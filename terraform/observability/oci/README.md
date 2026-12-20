# observability/oci

private Streaming、Connector Hub、APM domain、Connector Hub 用 dynamic group。

- operator API key は `oci-observability.env`（`TF_VAR_operator_*`）。
- topology（compartment / subnet / APM / log IDs）は `terraform.tfvars`。
  例は [terraform.tfvars.example](terraform.tfvars.example)。
- state: `observability/oci/ap-osaka-1/terraform.tfstate`。

```sh
cd terraform
./tofu.sh observability/oci plan
```
