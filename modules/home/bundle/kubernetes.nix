{ pkgs, ... }: {
  home.packages = with pkgs; [
    kubernetes-helm
    helmfile
    kustomize
    argocd
    kubectl
    kubectx
    k9s
  ];
}
