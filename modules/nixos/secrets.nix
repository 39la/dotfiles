# NixOS の復号 identity。service secret は、それぞれの consumer が宣言する。
{
  age.identityPaths = [ "/persist/var/lib/age/keys.txt" ];
}
