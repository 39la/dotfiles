locals {
  # 旧 oci-bootstrap root の output を手で運ぶのをやめ、同一 root 内で直接参照する。
  compartment_id = oci_identity_compartment.always_free.id
}
