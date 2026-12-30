# Ward packages for Linux

The signed apt and dnf repositories of [Ward](https://github.com/RicardoRB/ward-ai), for x86_64 and ARM64.

## Debian and Ubuntu

```bash
sudo install -d -m 0755 /etc/apt/keyrings
sudo curl -fsSL -o /etc/apt/keyrings/ward.asc https://packages.ward-ai.dev/ward.asc
sudo curl -fsSL -o /etc/apt/sources.list.d/ward.sources https://packages.ward-ai.dev/ward.sources
sudo apt update
sudo apt install ward
```

## Fedora and RHEL

```bash
sudo curl -fsSL -o /etc/yum.repos.d/ward.repo https://packages.ward-ai.dev/ward.repo
sudo dnf install ward
```

`dnf` shows the fingerprint of the signing key the first time. It must be:

```text
4D768A05B5E9232DE06BCCBE1DF3AAF6150B9061
```

`apt upgrade` and `dnf upgrade` then update Ward. The repositories hold only the latest published version;
older packages are in the [releases](https://github.com/RicardoRB/ward-ai/releases).

## Publish a release

After the release has its `.deb` and `.rpm` files:

```bash
npx wrangler@4.177.0 login
./publish.sh 0.14.0
```

It downloads the packages, checks their SHA-256, signs the indexes, installs Ward from the result on four
distributions, and deploys it to `packages.ward-ai.dev` on Cloudflare. It needs Docker, Node, and the private
key in `~/.config/ward-ai/linux-packages-signing-key.asc` (or the file that `WARD_SIGNING_KEY` names).

`ward.asc` is the public key. The build stops if the private key is another one, because every user would have
to trust the new key by hand.
