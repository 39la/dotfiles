# Compose workloads

このdirectoryは、OCI上で実行するDocker Compose service bundleの正です。
各serviceは`compose.yaml`と`service.json`を持ち、非secret設定、静的asset、起動前処理も同じdirectoryに置きます。

```text
compose/<name>/
  compose.yaml       # workloadの実装
  service.json       # state、backup、Tailnet、secret参照、tmpfiles
  config.env         # 非secret設定（必要なserviceのみ）
  config/            # Composeが読む静的設定
  prepare.sh         # 起動前のhost準備（必要なserviceのみ）
  secrets/           # age暗号化したsecret payload（必要なserviceのみ、値ごとに1ファイル <name>.age）
```

`service.json`の`secrets`は秘密値ごとに1エントリを宣言します（`name`、コンテナへenvで渡すなら
`env`、ファイルのパスを渡すなら`pathEnv`、envの組立先を分けるなら`envFile`）。payloadは値1つに
つき1ファイルで、bundle内の`secrets/<name>.age`にarmor形式のage暗号化で置きます。Compose runtimeが
apply時にhostのage identity（`/persist/var/lib/age/keys.txt`）で復号し、値を
`/run/compose-secrets/<service>/<name>`へ配置、env分はサービスのenvファイルへ組み立てます。
Nixはsecretの登録・復号に関与しません。

root `compose/`はNix式のservice descriptorを参照しません。NixはDocker daemon、host helper（rage等のバイナリ提供を含む）、
Tailscale daemonに限定され、container workloadはCompose runtime（`compose-runtime receive` / `apply`）と
標準Docker Composeで検証・運用します。

`runtimeEnvironment`の各値は、`{"path": "..."}`ならbundleまたはhost上のpath、
`{"value": "..."}`ならscalar valueです。pathとvalueを暗黙に推測しません。

Minecraftのmodpackは`pack/`にpackwiz metadataとして置き、third-party jar本体は原則としてGitへ含めません。
公開配布時はstate bucketとは別のartifact hostingを使います。

Compose内でhostから渡す値は`${VARIABLE}`として宣言できます。public configは`config.env`、runtime secretのpathや
host helperのpathはdeploy runtimeが注入します。secret値そのものをComposeやNix storeへ書き込みません。
